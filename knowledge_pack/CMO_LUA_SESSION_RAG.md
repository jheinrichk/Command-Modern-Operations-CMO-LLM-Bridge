# CMO LUA :: VERIFIED SESSION KNOWLEDGE
### Everything this project established the hard way, on CMO v1.09 / DB3000 v515

Each entry below was **observed in play**, not inferred. Where I asserted a cause
and was wrong, the retraction is recorded too, because the wrong hypotheses cost
more cycles than the right ones saved.

Paste the whole file into the mission field, or keep it alongside the bridge and
paste the sections that apply.

---

## 1. DOCTRINE

**Mission-level doctrine overrides side-level doctrine.** This is the single most
expensive lesson of the project. Setting `ScenEdit_SetDoctrine({side='Iran'}, ...)`
does nothing for units that are on a mission whose own doctrine says hold. A
mission built with `weapon_control_status_surface = 2` will not fire even when the
side is weapons-free and the mission is active. Symptoms look like "the swarm
launched but nothing attacked" and "the salvo never fired". Always set doctrine on
the **mission** as well as the side.

```lua
ScenEdit_SetDoctrine({ side = S, mission = M }, { weapon_control_status_surface = 0 })
```

**WCS values.** 0 = free, 1 = tight, 2 = hold. Weapons-tight still fires on
anything auto-classified hostile, which is enough to shoot down a civil airliner.
If something must never fire, use 2, not 1.

**A side-wide air release is dangerous with civil traffic present.** An action that
frees air weapons side-wide puts every SAM battery onto airliners. A small-boat
swarm has no reason to touch air doctrine; scope each release to the warfare domain
it actually needs.

**Doctrine can be read back.** `ScenEdit_GetDoctrine` returns a table with the same
field names. Always verify rather than trusting the setter's return.

---

## 2. POSTURE

**Postures drift during a run.** Iran↔Merchant was verified Neutral at H-hour and
found Hostile hours later, with nothing in the scripts changing it. Re-assert
critical postures periodically rather than setting them once at build.

**Hostile posture toward a neutral side makes its units valid targets.** With
Merchant hostile, Iranian coastal batteries spent 12 anti-ship missiles, 144
rockets and 654 shells on Iran's own detained merchant ships anchored in harbour,
because those were the nearest valid contacts.

**Posture is per-viewer for map colour.** Blue on the map means "friendly or
neutral to the side you are currently viewing as", not a property of the unit.

---

## 3. MISSIONS

**Assign units at build, not at runtime inside an event.** A mission that gets its
units from a script running inside a prompt can end up empty. Assign at build with
the mission inactive; activating then costs one flag instead of sixteen
reassignments that may not take.

**A unit belongs to one mission.** Assigning to a second moves it off the first.
Two missions that both want the same hulls will silently starve one of them.

**`ScenEdit_GetMission(...).unitlist` and `.targetlist` are countable** and are the
reliable way to confirm a mission is actually populated. Do this before trusting
any mission to do anything.

**Patrol subtypes confirmed on this build:** `AAW`, `ASW`, `SEAD`. Strike type
`land`. Others including `surface`, `asuw`, `Mine`, `MineClear`, `MCM`,
`SeaControl` and `Recon` are rejected with "missing mission sub-type".

**Mission zone binding does not work reliably.** Inline `zone`, inline `Zone`,
`SetMission` with either spelling, and reference-point GUIDs all produced
`zonepts = 0`. Aircraft still fly their missions correctly without it. Do not
spend cycles on this.

---

## 4. UNITS AND MOVEMENT

**Never judge movement from a readback in the same script that issued the order.**
A ship ordered to cruise reads `FullStop` and speed 0 microseconds later. This
error was made twice and produced two false "throttle is broken" diagnoses.
Judge movement in the *next* cycle.

**`ScenEdit_SetUnit` with `course` and `manualthrottle` works** on ships and
aircraft. Throttle 0 = stop, 2 = cruise, 3 = flank.

**`ScenEdit_SetUnit` with `base` works for aircraft on this build**, despite being
undocumented. The base wrapper is returned by `unit.base` and you must read
`.name` off it, or you will print the entire wrapper into your log.

**Aircraft with no home base fly until they run dry.** A route that ends anywhere
on the map leaves them loitering to exhaustion. Either give them a destination
airfield on their own side, or route them past the map edge.

**Placement is checked against terrain.** Ships placed on land and facilities
placed in water are both rejected at `ScenEdit_AddUnit`. Coastlines are finer than
they look: the Musandam peninsula, Qeshm and Larak all caught units that appeared
to be offshore. Expect to iterate.

---

## 5. EVENTS AND TRIGGERS

**`ScenLoaded` fires on a file load but NOT on a scenario reset.** A player who
restarts from the menu gets no opening event, so a scenario that depends on it for
setup is dead on restart. Add a backstop.

**`UnitRemainsInArea` with a `TD` in seconds works as a timer** when pointed at a
static facility that never moves. This is the reliable way to schedule timed
events; the `RegularTime` trigger's interval codes are undocumented.

**`UnitDestroyed` with only a side filter counts expended weapons as destroyed
units.** One run fired the Iranian-loss handler 176 times because Iran had spent
822 shells, rockets and missiles. Guard with `if tostring(u.type) == 'Weapon' then
return end`, or filter by `TargetType`.

**`ScenEdit_GetEvents` returns wrappers whose `description` is not the name you
passed to `ScenEdit_SetEvent`.** Matching on description will report your events as
missing when they exist. This produced a completely false "the opening events did
not build" diagnosis. Check several fields, or trust `SetTrigger` returning
"Existing event trigger" as proof the object is there.

**A failed trigger can take its event with it.** If a trigger references reference
points that do not exist yet, creation fails and the event in the same block may
not register. Create reference points before the triggers that use them.

**`UnitX()` inside an event action returns the unit that fired the trigger.** It is
documented and works.

---

## 6. SPECIAL ACTIONS AND PROMPTS

**`ScenEdit_MsgBox(text, 3)` is modal and pauses the simulation** while open.
On build 1900.20 it returns the button name, `'Yes'`, `'No'` or `'Cancel'`.
Older documentation gives 6, 7 and 2; reading the number made every answer in
Election Day Surprise v2 count as the decline. Accept both forms:
`local r = tostring(ScenEdit_MsgBox(t, 3)); local yes = (r == 'Yes' or r == '6')`.
This is what makes prompt-driven scenarios possible. (Corrected Dec 2026; the
earlier entry said 6/7/2 only.)

**`ScenEdit_SpecialMessage(side, html)` renders HTML**, including animated
GIFs. The scenario description field renders HTML too. There is no Lua setter
for the description or for a side briefing. Superseded in part by section 11:
in play mode `file:///` images are refused, so embed pictures as data: URLs,
and side briefings are edited through Edit HTML like the description.

**`ScenEdit_GetSpecialAction` needs `mode = 'list'`.** Without it the query returns
nothing and you will conclude your special actions were never created.

**`ScenEdit_PlayerSide()` tells you whether the human is on this side**, which is
how a prompt decides between showing a box and taking an AI default.

---

## 7. SCENARIO AND TIME

**Set both the current time and the start time.** `ScenEdit_SetTime` with only
`StartDate`/`StartTime` leaves the current time at the real-world clock. If that is
past start plus duration, the scenario ends on its first tick. Symptom: a freshly
built scenario immediately shows "The scenario has concluded".

**`VP_RunSimulation` and `VP_PauseSimulation` are Professional Edition only** and
are nil on Standard. Lua cannot start or stop the clock there.

**`VP_SetTimeCompression` exists and returns true**, but the UI may not reflect it.
Do not trust the return value as proof the compression took.

**Play and pause are one toggle button at one screen location.** Any automation
that clicks it must track state, and that state desyncs the moment a human clicks
it manually.

---

## 8. THE API SURFACE

**CMO API symbols are callable userdata, not Lua functions.** `type(x) == 'function'`
is false for every one of them. Probe existence with `_G[name] ~= nil`. This single
error made a working `VP_SetTimeCompression` report itself as missing for an entire
session.

**Confirmed absent on this build:** `ScenEdit_GetEventActions`,
`ScenEdit_GetLoadouts`, `ScenEdit_GetAircraftLoadouts`, `ScenEdit_QueryUnitDB`,
`ScenEdit_GetDatabaseInfo`, `VP_GetLoadout`.

**`ScenEdit_QueryDB` handles weapons, mounts and sensors only.** There is no Lua
route to look up a unit class or its DBID. Those must come from the database viewer
or a prior extraction.

**`UI_OpenNewDatabaseWindow(type, dbid)` opens one specific entry.** It is not a
search window.

---

## 9. DATABASE IDENTIFIERS

**DBIDs are namespaced per platform type.** Ship 3226 and aircraft 3226 are
different things. Any validation must compare within type.

**Name searches return the wrong national variant constantly.** In one pass of nine
aircraft: the P-8A was South Korean, the MQ-9A French, the F-35A Norwegian, the
F-35C listed under a "Junkyard" operator, and the MH-60R was flagged Hypothetical.
Every one is named exactly what you expect. Always check `operator_country`,
`operator_service`, `hypothetical` and `deprecated`.

**A wrong-nation aircraft carries wrong-nation weapons.** The South Korean P-8A
came with a K-745 Blue Shark torpedo, which is how the error was noticed at all.

**Aircraft loadouts must be validated against the airframe.** The
aircraft-to-loadout relation is a separate table; a loadout ID alone means nothing.
Loadout 3 is "Reserve" and 4 is "Maintenance" — both mean unarmed, and an aircraft
holding one will not generate sorties.

**Weapon quantities live in `DataWeaponRecord.DefaultLoad`.** A `quantity` column
in a naive extraction is a component index, not a count.

---

## 10. PROCESS RULES, EARNED

**Measure before asserting a cause.** Five hypotheses were asserted and disproven
in this project: loadout, base condition, doctrine, detection and proximity, all
for a single "units will not act" symptom. The actual cause was found by measuring
ranges and reading target lists.

**A silent success is not a success.** `SetUnit`, `SetDoctrine` and
`AssignUnitAsTarget` all return true while doing nothing. Read the value back every
time.

**Report failures loudly at build time.** A build that printed `created=150
failed=0` while 25 units were missing wasted a full session. Print the side, type,
name, DBID and the full CMO error for every failure.

**An empty target list means the AI takes the nearest contact.** Coastal batteries
with no assigned targets will shoot whatever is closest, including their own side's
detained ships.

**Check the state flags before "correcting" state.** Six missions were switched off
because an earlier expectation said zero should be active, when in fact the opening
event had legitimately activated them. `h26_opened` said so and was not read.

**Size a run window to the next decision point, minus a margin.** Windows longer
than the gap consume the decision unattended and the AI default is taken for both
sides. This spoiled two full playtest runs.

## 11. SCENARIO SETUP FROM LUA (learned 20 Sep 2026, v1.09 build 1825.15)

- **`ScenEdit_UpdateRSetting(name, bool)` sets every realism option.** Documented names: DetailedGunFireControl, UnlimitedBaseMagazines, AircraftDamage, RealisticSubComms, LandTypeEffects, LandTypeEffects_Advanced, CommsDisruption, WeatherAffectsShipSpeed, ACS_NAW_Limitations, AllowLandingPlannerInstantLoading (Pro only). Undocumented names this build accepts: **CommsJamming, DroneAutonomyLevels, VariableBurnoutSpeed, ASCMTerrainFollowingRestriction**. The function returns true only for a valid name, so probing is safe. A rebuild resets them; set them in the build.

- **`ScenEdit_SetSideOptions({side=, computerControlledOnly=true})` makes a side non-selectable**, and `proficiency=` sets its skill; both read back on the Side wrapper. No editor ticking needed.

- **`ScenEdit_RunScript(fullpath, true)` runs a file from anywhere** (customPath=true), so a one-line console command chains build, embed, settings and `Command_SaveScen(path)`. The Lua console's paste limit and the Load Script dialog both disappear.

- **No Lua field exists for the scenario description or a side briefing.** The live wrapper field lists (`obj.fields`) were probed on this build: nothing description-like on the Scenario wrapper, nothing briefing-like on the Side wrapper. Those two remain pastes through Edit HTML.

- **Play-mode HTML is a WebView2 page with no origin.** Chromium refuses file:// images for it ("Not allowed to load local resource"); the editor's older control allows them, which is why pictures show in the editor and not in play. Embed pictures as data: URLs, stored in the keystore for prompt windows and inline for briefings and the description. A 1 MB keystore value was accepted.

---

## 12. SUROVIKIN'S RETURN (The Fortress Belt, builds 5.3 to 5.9S2, Oct to Dec 2026)

Learned building, patching and playtesting the four chapters through CONN on
CMO build 1900.x. Paragraphs led by UNTESTED are claims a run has not yet
confirmed; the bridge stores them as untested lessons.

**`ScenEdit_ExecuteSpecialAction(sideName, actionName)` fails on this build**
with NLua "Invalid arguments to method call" when given two strings. To run a
scenario's special action from the console, repeat what its own script does:
put the action's item on the scenario's queue and run the event action that
serves it with `ScenEdit_ExecuteEventAction('<action name>')`.

**`ScenEdit_ExecuteEventAction('<action name>')` runs an event action at once
from the console**, and globals set from the console beforehand are visible to
that LuaScript action in the same session. This is how a playtest script drove
the chapter dispatcher (SR_DISPATCH) directly.

**A single LuaScript event action of about 1 MB (21,000 lines) loads and runs.**
Size of the action is not a limit; the time it takes on every firing is.

**An aircraft that runs dry in the air stalled CMO at the same game time in
every run.** In chapter 1 a Ukrainian Leleka-100 recon drone reached empty at
05:30Z; the clock stopped advancing there whatever the decisions, and console
scripts printed nothing after it. Keeping the recon drones fuelled or sending
them home (build 5.9S2) removed the stall, confirmed in a Dec 2026 playtest.
Never let an AI-flown aircraft reach empty fuel; give slow drones their own
fuel watch.

**An "airborne" test by speed and altitude above sea level is wrong both
ways.** A watchdog that took speed over 60 kt as flying missed a 25 kt drone,
and parked Su-25s and Ka-52s on a high airfield read above 150 m, so a test of
"speed over 60 kt or altitude over 150 m" counted all eight parked aircraft as
flying and no strike run was sent. Test the unit's condition (Parked, Readying,
Taxiing) or altitude above the ground instead.

**A fuel rule keyed on one condition word and one fuel record can silently do
nothing.** The 15% send-home rule acted only when CMO reported "Airborne" and a
single fuel record; with other wording or two records it gave no order and
logged nothing. Log every unit a safety rule examines and skips, not only the
ones it acts on.

**A repeated send-home order is not proof the first one took.** One drone was
sent home at 15% and again at 5% fuel 15 minutes later. Read the unit's state
back after the order and escalate (new course, new base) when it has not
changed.

**Event script time caps the usable time compression.** The chapter's minute
check took about 3.4 s and its 5-second checks about 1.1 s more, so about
4.6 s of script ran for every game minute and the game could not pass about
13x at any setting. Under load the clock also moved 0.28 to 0.75 game seconds
per real second at x5. Size a run window from the fastest rate seen, and keep
periodic work light.

**Keep repeating events to 15, 30 and 60 minute loops, each light.** No
10 minute loops; 1 and 5 second regular-time triggers only for brief, bounded
work. A forum player reported freezes every 30 minutes on build 5.5.
A unit-destroyed event that runs heavy work fires once per loss (96 times in
one chapter run); have it queue the unit and return.

**Dropping contacts by script floods the message log.** With a GNSS script
dropping contacts every 5 seconds, Ukraine logged 6,369 new contacts in 2.5
hours and gained or lost contact lines were 72% of 35,655 log messages.

**CMO strike missions with standoff weapons often never fired.** In the build
5.3 playtest CMO turned Su-34 glide bomb and Su-25 / Ka-52 rocket sorties home
before release, and the script had to resolve the strikes. A bearing-only
launch CMO accepts but does not fire leaves the aircraft closing on the
target: send it home after one minute.

**UNTESTED: flying a standoff run by script fixes it.** Build 5.4 flies each
run to a release point outside air defence reach and launches there (a
bearing-only launch where the database allows it, otherwise the script
resolves the weapons). The Dec 2026 playtest still saw Su-25s return without
firing; confirm releases by rounds remaining.

**A once-a-minute release check misses fast aircraft.** At 575 kt a Su-34
covers about 17.7 km a minute, more than the 8 km width of a 4 km release
circle, so both passes fell between two checks and CMO sent the aircraft home
with all 8 bombs. Release at the first check inside the circle or once
the distance to the point starts to grow, or size the circle from the speed.

**A sortie that comes home with its weapons is a different outcome from one
that never left.** A glide run CMO turned home was logged "could not take off"
because the script found it parked in mode go. Mark a run once airborne, and
count "came back with its bombs" separately.

**HTML fields: keep the description, each side briefing and each end screen
under 30,000 characters.** The Surovikin's Return fields were kept to that
limit with their pictures embedded.

**Scenario Features as released: limited magazines, terrain type not
Advanced.** Build 5.5 shipped with unlimited magazines and Advanced terrain (not
recommended by the developers) ticked, and a forum player asked whether that
was intended. Mobile units (artillery, launchers such as
Iskander and Geran, drone teams, decoys) must not be autodetectable; fixed
sites may be.

**A Steam update can move a scenario to a newer database.** The chapter
descriptions said DB3000 v515 while the scenarios already used v519. Read the loaded database before
stating it in a description, and recheck DBIDs after a database change.

**The player must sit on the playable side, not on a computer support side.**
Prompts and special actions belong to the playable side (Russia, not Russian
Strike Forces). Check `ScenEdit_PlayerSide()` at the top of any player-side
script.

**UNTESTED: unit fuel can be set by writing the fuel table back.** Read
`u.fuel`, change each record's `.current` and assign the table back with
`u.fuel = f`; the chapter scripts use this for the A-50U. Read it back after
writing.

**UNTESTED: one launch order per rocket makes CMO fire a full pod.** Build 5.6
gives one launch order per S-13 rocket on a Su-25 loft run so CMO fires the
whole pod salvo. Not yet confirmed by readback of rounds remaining.

**UNTESTED: the "engage ambiguous targets" doctrine lets HIMARS and Lancet
missions fire on uncertain positions.** CMO accepted the setting in build 5.4,
but a run where those missions fired because of it has not been seen; the
script fallback still flies the strike.

