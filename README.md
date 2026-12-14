# CMO LLM Bridge

![CMO LLM Bridge running with Command: Modern Operations](Screenshot%202026-10-28%20120109.png)

**CONN** is a desktop control panel that connects an AI chat to the **Command: Modern Operations (CMO)** Lua Script Console. It lets an LLM build, test and refine scenarios while checking what CMO actually returns.

Instead of just producing Lua to copy by hand, CONN carries a request through **design → execute → test → review → improve**. The operator can pause or stop the process.

## What it can do

- **Scenario creation and editing:** Generate and run CommandLua, inspect a loaded scenario, test changes and refine them.
- **Live feedback:** Return CMO console results to the LLM rather than relying on its assumptions.
- **Local CMO reference the LLM can query:** A reply line such as `-- BRIDGE_QUERY: API ScenEdit_SetUnit` or `-- BRIDGE_QUERY: LOADOUTS F-35A` gets exact signatures, DBIDs and complete loadouts from the included library and DB3000 catalog, without running anything in CMO.
- **Lessons that know their status:** Findings are kept as verified, untested or known false, so wrong guesses do not build up. Repeated failures widen the search instead of repeating it.
- **Safety:** An agent guard stops a run when the chat reply shows agents or sub-processes. Lua that would start a shell or delete files is refused.
- **Desktop control:** Arrange windows, calibrate screen targets, follow progress and save a record of each run.
- **Play options:** Monitor normal play or use LLM-assisted and turn-based modes with the separately installed IKE framework.

![CONN desktop control panel](docs/images/conn-live-mode.png)

## Get started

**You need:** Windows, Python 3.10 or later with Tkinter, Command: Modern Operations with its Lua Script Console and an LLM chat in your browser. CONN controls the visible chat and console; it does **not** need an LLM API key.

Download and extract the project, then open PowerShell in the extracted folder:

```powershell
python -m pip install -r requirements.txt
python conn.py
```

`make_conn_shortcut.bat` adds a CONN shortcut with its icon to the Desktop and Start menu. `CONN.pyw` starts CONN without a console window.

Once CONN opens:

1. Open CMO, its Lua console and your LLM chat. In CONN, identify the windows and calibrate the targets. Nothing is calibrated in advance.
2. Run **Preflight**.
3. Enter your scenario request and press **Start**. CONN runs live: it clicks and types on the real screen. **Ctrl+Alt+X** aborts.

**First-time calibration is required.** Follow the [Setup Guide](docs/SETUP.md).

## Modes

| Mode | Purpose |
| --- | --- |
| **Scenario Development** | Build, test and refine a scenario (opening stage DESIGN, AUDIT or PLAYTEST) |
| **Normal Play** | Play manually while CONN monitors |
| **Player vs LLM** | Play against an LLM-controlled opponent |
| **LLM vs LLM** | Let two model commanders take turns |
| **Head to Head PBEM** | Exchange turns using IKE |

The last three modes depend on the separate [IKE project](https://github.com/musurca/IKE) and additional configuration. CONN drives the clock with the calibrated play/pause button; time compression is set by hand in CMO.

## Learn by example

[`examples/Election Day Surprise/`](examples/Election%20Day%20Surprise/README.md) is a complete scenario built from Lua in six parts. It includes its database audit, HTML briefings and a test harness that plays it against a mock of the CMO API. The [Scenario Design Checklist](docs/SCENARIO_DESIGN_CHECKLIST.md) collects what made the published scenarios playable. CONN indexes both, so the LLM can draw on them too.

## Scenarios by the author

Examples of the author's CMO scenario work using a CONN-assisted design and scripting workflow:

- [**Orbittoblast**](https://steamcommunity.com/sharedfiles/filedetails/?id=3830546106): orbital warfare, debris and effects on the conflict below.
- [**Election Day Surprise**](https://steamcommunity.com/sharedfiles/filedetails/?id=3827337947): a decision-driven Middle East escalation crisis.
- [**Surovikin's Return: The Fortress Belt**](https://steamcommunity.com/sharedfiles/filedetails/?id=3813282207): a four-part Donbas campaign with drones, electronic warfare and linked choices.
- [**Hormuz 2026: The Southern Route**](https://steamcommunity.com/sharedfiles/filedetails/?id=3808807124): convoy protection, mines and escalation in the Strait of Hormuz.

These are separate Steam Workshop releases; **CONN is not required to play them**. See the [Scenario Gallery](docs/SCENARIOS.md).

## Help

- [**Setup Guide**](docs/SETUP.md): install, database, window detection, calibration and a first run.
- [**Using CONN**](docs/CONN.md): controls, modes, workflow and common problems.
- [**CONN Reference**](docs/CONN_REFERENCE.md): every setting, the library queries, safety checks and files.
- [**Scenario Design Checklist**](docs/SCENARIO_DESIGN_CHECKLIST.md): what to settle before and after a build.
- [**Scenario Gallery**](docs/SCENARIOS.md): published CMO examples.
- [**Project Wiki**](https://github.com/jheinrichk/Command-Modern-Operations-CMO-LLM-Bridge/wiki): additional reference.

**Important:** CONN executes real changes in CMO. Use a copy of a scenario while testing. The included catalog is DB3000 v515; after a CMO update to a newer database, refresh it as the Setup Guide describes. This is an independent community project, not an official Matrix Games/Slitherine application.
