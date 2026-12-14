# Scenario design checklist

[Back to overview](../README.md) · [Setup Guide](SETUP.md) · [Scenario Gallery](SCENARIOS.md)

What made the earlier scenarios playable (Hormuz 2026, Election Day Surprise,
Surovikin's Return, Haiti 2026). Work through it before the first build and
again before you publish. The bridge indexes this file, so the LLM can ask
for it with `-- BRIDGE_QUERY: SEARCH design checklist`.

## 1. Before you build

- **One sentence of premise.** Who fights whom where and when. What the player decides.
- **The player's side and role.** Say which side the human plays and whether the other side is playable (hotseat, PBEM) or computer-run.
- **Length.** Long scenarios froze in play (Surovikin's Return). 12 to 72 hours of game time is a safe range; keep the decision points dense.
- **Victory.** Write down what earns points for each side and what costs them. Use numbers. A path to victory that is not combat (a ceasefire, a negotiated outcome) can pay as much as a military one.
- **Decisions.** List each decision point: who decides, the choices, what each choice changes. A ladder of 5 to 10 decisions is enough.
- **Real data.** Check units, bases and positions against current sources. Name real governments and leaders where the scenario depends on them.

## 2. Database and order of battle

- **Read the loaded database version** before writing it anywhere. A Steam update can move a scenario to a newer database.
- **Never guess a DBID.** Look each one up by type (DBIDs are numbered per type). Check the operator country, the service and the year. Avoid hypothetical or deprecated entries. Keep the audit as a table (see the example's `EDS_DBID_AUDIT.md`).
- **Pair every aircraft with a valid loadout** for that airframe. Without one it will not launch.
- **Stand-ins.** When a real unit has no database entry, pick the closest one and write the substitution down.
- **Placement.** CMO rejects facilities in water and ships on land. Retry a rejected unit on nearby offsets and print where it went.
- **Today's conditions.** Empty magazines, damaged bases or crated aircraft are set by script and must be re-applied: CMO repairs facility damage within about an hour.

## 3. Scenario settings

- **Limited magazines, terrain type not Advanced** (the developers do not recommend Advanced terrain).
- **Mobile units are not autodetectable:** artillery, mobile launchers, drone teams, decoys. Fixed sites may be.
- **Start time and current time both set.** Make the duration one hour longer than play as a backstop.
- **Air refuelling off** unless the scenario needs it: aircraft queued on tankers ran out of fuel.

## 4. Missions and doctrine

- **Build missions inactive** with mission doctrine at HOLD. Release them from events.
- **Mission doctrine overrides side doctrine.** Set both and read both back.
- **Assign units at build time**, not inside a prompt.
- **Give batteries explicit targets.** An empty target list lets the AI shoot the nearest contact, including its own side's ships.
- **Strike missions: one per base or carrier,** given only targets within 60 to 80 % of the loadout's radius. Flights sent to the edge of their radius crashed; flights with nothing in reach circled their base.
- **Partial flights allowed** (pairs from one deck often cannot form a full flight).
- **Stand-off weapons:** CMO strike missions often turned glide-bomb and rocket sorties home before release. Plan a scripted release point outside air defence reach. Confirm releases by rounds remaining.

## 5. Events and the clock

- **Keep repeating work light:** one hourly engine plus 15 and 30 minute checks at most. No 10 minute loops; 1 and 5 second triggers only for brief, bounded work.
- **A unit-destroyed event fires for every loss** (and for every expended weapon with only a side filter). Queue the unit and return; do the heavy work on the timer.
- **`ScenLoaded` does not fire on a reset.** Give the opening a timed backstop.
- **Keep all state in the keystore** as strings (decision and its time), so a save and reload resumes exactly.
- **Rolls are made once** and stored, so a reload replays the same outcome.

## 6. Aircraft safety

- **Never let a computer-flown aircraft run dry in the air.** An empty recon drone stopped the game clock at the same time in every run.
- **Fuel watch by distance to base,** not a flat 15 %. Test "airborne" by the unit's condition (Parked, Readying, Taxiing), not by speed or altitude above sea level: slow drones fly 25 kt and high airfields sit above 150 m.
- **Read the unit back after a send-home order;** a repeated order is not proof the first one took.

## 7. Player interface

- **Decision windows pause the clock** and offer YES, NO and CANCEL. Have a fallback when the HTML window is missing.
- **Read the answer as the button name or the number** (`'Yes'` or `6`). An answer that cannot be read changes nothing and says so.
- **Special actions as the player's controls,** named by side, plus a SITREP and a popups on/off switch.
- **One window per decision or turning point.** Routine events go to the message log only.
- **Pictures:** play-mode windows do not load `file:///` images. Store them in the keystore as `data:` URLs. Keep every window, the description and each briefing under 30,000 characters.
- **The description and briefings are HTML pasted with Edit HTML;** there is no Lua setter for them.
- **Photographs must match the card's subject.**

## 8. Verify before CMO

- **Parse every file** and every embedded event script.
- **Check every CMO function name** against the local API index; never invent one.
- **Run the build against a mock** and play the main paths (see the example's `qa/harness.py`).
- **End each build part with counts and readbacks,** and a final read-only verify part that prints READY or a numbered warning list.

## 9. Playtest and publish

- **Playtest each side** at the time compression you will recommend. Size every run window from the fastest game-time rate seen.
- **Watch for:** aircraft circling bases, aircraft running out of fuel, missions that never launch, unopposed enemy groups, a clock that stops at the same time every run.
- **Fix in small patches,** one aspect at a time. Never undo a confirmed fix.
- **Before publishing:** check Scenario Features, the database version line in the description and that no development keys or test units remain. Then save with File > Save As.

See [`examples/Election Day Surprise/`](../examples/Election%20Day%20Surprise/README.md) for a complete build that follows most of this list.
