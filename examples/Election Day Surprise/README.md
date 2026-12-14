# Election Day Surprise: example scenario build

A complete CMO scenario built entirely from Lua, kept here as a worked example
for the bridge and for anyone learning CMO scripting. Concept: alby001.
Scenario design and build: Johannes Kohler.

Command: Modern Operations v1.09 or later, DB3000 v515, Lua 5.4 console.
Start 01 Nov 2026 0000Z, 72 hours. The United States (the player, as the
President) faces Iran on a nine-rung escalation ladder; Israel, the Gulf
states and three axis groups join as the war grows. Iran is playable for PBEM
or hotseat.

Scope of this copy: the final build only. Earlier versions, the photographs
and the photo tool are left out. The build runs without photographs (see
Pictures below).

## Files

| File | What it is |
|---|---|
| `EDS_00_sides_time.lua` | Blank scenario, start and current time, 72 h of play, eight sides, realism options, postures, side doctrine HOLD, nuclear release NO, no air refuelling |
| `EDS_01_refpoints_keys.lua` | Patrol and support boxes as reference points; the keystore state machine reset; design switches |
| `EDS_02_units.lua` | 541 units with checked DBIDs and loadouts; a placement guard that retries a unit CMO rejects (water, land) and prints the move; magazines emptied to model today's stocks |
| `EDS_03_missions.lua` | 53 missions, all inactive with mission doctrine HOLD, units and in-reach targets assigned, flight sizes and fuel doctrine set, every setting read back |
| `EDS_04_events.lua` | The game: 16 special actions, 90 events, the hourly clock, the ladder, the oil price, the Gulf collapse rules, the fuel watchdog, scoring and six endings |
| `EDS_05_verify.lua` | Read-only audit of everything above; ends with `VERIFY: READY` or a numbered warning list |
| `EDS_BUILD_ALL.lua` | Parts 00 to 05 in one file, each in its own `do ... end` scope. Generated from the parts; edit the parts |
| `EDS_RUN_ME_oneliner.lua` | The one `ScenEdit_RunScript(path, true)` line that runs the build |
| `EDS_DBID_AUDIT.md` | Every unit row checked against the v515 catalog: DBID, entry, operator, year, loadout and stand-ins, plus the reach table for strike missions |
| `briefings/` | Scenario description and side briefings as HTML, each under 30,000 characters. Paste with Edit HTML |
| `qa/` | A Lua mock of the CMO API, the design data and the harness that verifies the build before it reaches CMO |

## Build it

1. Save anything you care about. Part 00 builds a blank scenario. Keep the clock paused.
2. Copy this folder to `...\Command - Modern Operations\Scenarios\Election Day Surprise\`.
3. Paste the line in `EDS_RUN_ME_oneliner.lua` into the Lua console (edit the path if you used another folder).
   The build is larger than the console paste limit, so `ScenEdit_RunScript` is the route. To build in steps, run parts 00 to 05 in order the same way.
4. Read the end of the output. Part 02 prints `created=541 ... FAILED=0` and any placement moves. Part 03 prints `missions ok=53 failed=0`. Part 05 prints `VERIFY: READY`.
5. Paste the three pages in `briefings/` into the scenario description and the two side briefings with Edit HTML.
6. File > Save As, then playtest each side.

Nothing in the build arms, moves or fires anything until the scenario starts: postures toward Iran start Unfriendly, every mission is inactive with doctrine HOLD and radars are passive.

## What it shows

These are the patterns worth copying. Each one is in the file named.

| Pattern | Where |
|---|---|
| Build in parts, one concern per part, each ending with a printed count and a `RAG_NOTE` for what it learned | all parts |
| Set start time AND current time, plus a duration one hour longer than play as a backstop | 00 |
| Check every DBID against the catalog by type (DBIDs are namespaced per type) and pair every aircraft with a valid loadout | 02, `EDS_DBID_AUDIT.md` |
| Placement guard: retry a rejected unit on rings of offsets and print where it went | 02 |
| Build missions inactive with mission doctrine HOLD; events release them. Mission doctrine overrides side doctrine | 03, 04 |
| Read every setting back after setting it (a silent `true` is not success) | 03, 05 |
| One strike mission per base or carrier, given only targets within a share of its loadout radius, so no flight is sent beyond its fuel | 03, audit reach table |
| A keystore state machine: every decision and its time are string keys (`eds_r1`, `eds_r1_t`), so a save and reload resumes exactly | 01, 04 |
| Special actions as the player's controls, named by side (`PRESIDENT // ...`, `IRAN // ...`) | 04 |
| Decision windows with YES, NO and CANCEL that pause the clock. Fallback chain: HTML window, then `ScenEdit_MsgBox`, then the plain dialog | 04 `window()` |
| Read the answer as the button name or the number (`'Yes'` or `6`); an answer that cannot be read changes nothing and says so | 04 |
| One hourly engine on a timer (a `UnitRemainsInArea` trigger on the static Diego Garcia airfield) instead of many repeating events | 04 |
| A fuel watchdog that sends an aircraft home by distance to its base, not at a flat 15 % | 04 WATCH |
| Launchers refilled with `ScenEdit_AddReloadsToUnit` per mount and weapon | 04 section 7 |
| CMO repairs facility damage within the hour, so the build's damage state is kept in the keystore | 04 section 6b |
| Scoring with `ScenEdit_SetScore` plus an epilogue assembled from what actually happened | 04 |
| A bridge control mode: keystore `eds_ctl_<side>` = `LLM` makes the decision actions read `eds_ans_<side>` instead of opening a window, so an LLM can play a side through the console | 04 |
| A test harness that runs the whole build and eleven playthroughs against a Lua mock before anything reaches CMO | `qa/` |

## How it plays

The scenario opens 60 seconds after the clock starts (a backstop, because `ScenLoaded` does not fire on a reset). It asks once who is playing and opens the intro window.

| Rung | Side | Choices (YES / NO / CANCEL) |
|---|---|---|
| P1 Disperse | Iran, before any shot | Hide 16 launcher battalions |
| R1 Opening strike | President | FULL / LIMITED (the sites on the route only) / STAND DOWN (ends the scenario) |
| R2 Riposte | Iran | MASS on every base and the Israeli air bases (the axis joins) / LIMITED / not yet |
| R3 Counter-value | President | FULL with Israel / KHARG ONLY / not yet |
| R4 Break the GCC | Iran | FULL oil, power and water / OIL ONLY / not yet |
| R6 Fleet strike | Iran | ALL-OUT / CARRIERS ONLY / not yet. Hormuz closes |
| R7 Nuclear release | President | TEHRAN / COUNTERFORCE / withhold |
| R8 Strike Israel | Iran | CITY / MILITARY / not yet |
| R9 Israel answers | computer | Jericho on Tehran after CITY; an IAF strike after MILITARY |
| CEASEFIRE | either side | Propose, accept or reject. Accepted ends the scenario |

A Gulf state falls 2 h after its capital loses its desalination or 60 % of its weighted oil, power and water is destroyed; US aircraft at its bases are grounded. A game oil price (baseline 82 dollars) rises with each escalation and each oil facility destroyed. Every point value and the oil model are in `PEN` and `oil_price()` at the top of CORE in `EDS_04_events.lua`.

Endings: stand down, ceasefire, the full ladder or the 72 h limit. The epilogue names the side that lost less.

`PRESIDENT // SITREP` and `IRAN // SITREP` show the ladder, the oil price, each Gulf state, losses and score. `// POPUPS` switches event windows off (decisions always open a window). `// SETUP` switches between solo and PBEM.

### Design switches (keystore, string "1" = on)

| Key | Effect |
|---|---|
| `eds_unlimited` | Iranian launchers refilled every 2 h |
| `eds_ramp` | A base hit destroys 1 to 3 aircraft parked there |
| `eds_radr` | A base's repair team reopens the runway 3 h after a hit if it is alive |
| `eds_stage_human` | A human President's R1 goes in two waves like the computer's |
| `eds_prewar` = `off` | Stops restoring the pre-war base damage each hour |

The build resets these keys. Set them after the build and before you save, for example `ScenEdit_SetKeyValue("eds_stage_human", "1")`.

## Pictures

The windows can show a photograph per card. They are not included here. To add your own, store a JPEG as a data URL under the card's key, for example:

```lua
ScenEdit_SetKeyValue("eds_img_r1_strike", "data:image/jpeg;base64,...")
```

The card keys and their captions are the `PICS` table near the top of `EDS_04_events.lua`. Play-mode windows do not load `file:///` pictures, which is why the keystore is used. Keystore `eds_pics` = `off` leaves pictures out. Keep each window, the description and each briefing under 30,000 characters.

## Run the QA harness

```
pip install lupa
python qa/harness.py "C:\path\to\CMO_LLM_Bridge\knowledge_pack"
```

It parses every file, runs the full build against the mock, checks every CMO symbol against the knowledge pack's API index, compiles every embedded event script and plays eleven runs (the full ladder, solo against the computer, stand down, a first strike by Iran, ceasefires, each collapse rule, an unreadable answer and the 72 h ending). It ends with `HARNESS: ALL CHECKS PASSED`. Re-run it after any edit.

The mock is not CMO. It proves the logic and the state machine, not CMO's behaviour.

## Confirm on your end

Read these in the build output the first time you run it:

- Part 03 prints the naval patrol type CMO accepted (`naval patrol: ...`). On `strike` the boats are a fixed target list.
- Part 03 prints `fuel doctrine Joker20 / YesLastUnit` under each strike mission. If it prints nothing, set Joker and "RTB when the last unit reaches it" in the Mission Editor.
- Part 04 prints `window layer: HTML windows`. Otherwise the plain boxes are used.
- Part 04 prints which timer drives the fuel watchdog.
- Parts 00 and 05 print `refuel=1` (air refuelling not allowed).
