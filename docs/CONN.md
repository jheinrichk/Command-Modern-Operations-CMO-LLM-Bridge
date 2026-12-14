# Using CONN

[Back to overview](../README.md) · [Setup Guide](SETUP.md) · [CONN Reference](CONN_REFERENCE.md) · [Scenario Gallery](SCENARIOS.md)

CONN is the main control panel for CMO LLM Bridge. It transfers Lua from an LLM chat to the CMO Lua Script Console, reads actual console output and returns that output to the model, so the next step is based on observed results.

```powershell
python conn.py
```

![CONN in live mode](images/conn-live-mode.png)

## The controls

| Control or area | What it does |
| --- | --- |
| **Mission** | Enter the scenario request and select the opening stage (DESIGN, AUDIT or PLAYTEST) |
| **Mode** | Choose scenario development, normal play or a supported turn-based mode |
| **Layout** | Arrange and restore the CMO, Lua console, chat and CONN windows |
| **Calibration** | Mark the on-screen targets, listed in the order a run uses them |
| **Monitor** | Show the current stage, the run so far, Lua sent, console output and errors |
| **Play** | Set commanders and options for turn-based modes |
| **Preflight** | Check windows, anchors, folders and the knowledge base before starting |
| **Settings** | Timings, your time compression, chat matching, attachment handling, library and safety switches, hover help |
| **Start / Pause / Step / Abort** | Run the workflow, hold it for inspection, advance one step or stop |

CONN always runs live: Start clicks, types and pastes on the real screen. The Monitor can be undocked as a narrow always-on-top panel.

## Scenario creation

A request normally follows this sequence:

```text
DESIGN → EXECUTE → TEST → EVALUATE → REFINE → RETEST → REPORT
```

1. **Design:** The LLM proposes a Lua step based on the request and the local CommandLua reference.
2. **Execute:** CONN checks the script and sends it to CMO.
3. **Test:** CONN runs the clock for a test window at the compression you set and pauses it. A reply that says `BRIDGE_CONTROL: PAUSE` or prints `TEST_GATE: CLOSED` holds the clock instead.
4. **Evaluate:** CMO's actual results are returned for inspection.
5. **Refine:** The LLM fixes observed errors or adjusts the scenario, then retests.
6. **Report:** The run ends with a summary and a record of the executed steps.

For a **loaded scenario**, choose **AUDIT**: CONN reads the scenario out of CMO and the LLM evaluates it before changing anything. **PLAYTEST** lets the LLM play a side. A failed script prompts a repair cycle instead of being treated as success.

A successful-looking LLM message does not prove a script ran; use the returned CMO output.

## The library the LLM can ask

Instead of guessing, the LLM can put query lines in its reply. CONN answers them in the next prompt without running anything in CMO:

| Query | Answer |
| --- | --- |
| `API ScenEdit_SetUnit` | Full signature, parameters, return value, examples |
| `PROPS unit` | Readable and writable properties |
| `DB F-15 country=Israel year>=1990 type=Aircraft` | Catalog search by name, country, service, year |
| `DBID 4935 type=Aircraft` | What a database ID is |
| `LOADOUTS F-35A` | Every loadout of an airframe and its weapons, complete |
| `LESSONS special action status=verified` | Lessons learned in earlier runs |
| `SEARCH design checklist` | The guides, the example scenario and the reference |

`python cmo_rag.py --ask "HELP"` lists every kind. Lessons carry a status: **verified** (a run printed it), **untested** or **known false**. Repeated failures widen the retrieval instead of sending the same material again.

## Play modes

| Mode | What happens | Requirements |
| --- | --- | --- |
| Scenario Development | CONN runs the design and testing workflow | CMO + LLM chat |
| Normal Play | The human plays and CONN monitors | CMO |
| Player vs LLM | An LLM gives orders for an opponent | IKE and calibration |
| LLM vs LLM | Two model commanders alternate under checks | IKE and calibration |
| Head to Head PBEM | Turns are exchanged as save files | IKE and calibration |

[IKE](https://github.com/musurca/IKE) is an independent project and is **not included**. CONN's IKE conversion works on a copy to preserve the original scenario.

## What makes a run safer

- **Preflight** finds missing windows, unset calibration targets and missing knowledge files.
- **Syntax and API checks** screen generated Lua before it runs; a function CMO does not have is blocked.
- **The agent guard** stops the run when the chat reply shows agents, sub-agents or spawned processes.
- **The sub-process blocker** refuses Lua that calls `os.execute`, `io.popen`, `os.remove` and similar.
- **Side and editor restrictions** limit certain actions in play modes.
- **Output matching** tells a new CMO response from older console text.
- **Pause, Step and Abort** keep the operator in control; **Ctrl+Alt+X** aborts from anywhere.

These checks reduce mistakes but cannot guarantee that generated Lua is logically correct. Always test on a copy of a scenario.

## Where to see the result

The **Monitor** shows the current stage, the run so far, retrieval level, queries answered and recent Lua and CMO output. Each run also saves a session with an event history, the full transcript, Lua scripts, changes between scripts and a summary report.

## Common problems

**CONN cannot identify the chat or console.** Check each window's title and **Settings → Windows**. Then refresh windows.

**The wrong control is clicked.** Check the calibration overlay and the window binding. Check whether browser zoom or display scaling changed. Recapture the point and use **Test click**.

**The model response cannot be copied.** Make a Lua code block visible and recalibrate its Copy button and the jump-to-bottom arrow.

**Lua returns an error.** Check the CMO output and whether the function or DBID is valid for your edition and database. The LLM repairs it in a bounded cycle and can query the exact reference.

**The run stops with AGENT GUARD.** The chat page used agents or tools. Turn those modes off in the chat and start again.

**A run appears stalled.** Pause, read the Monitor and check chat reply waits, attachment handling and the required anchors. Abort if a calibration problem might cause an unintended action.

**The mode needs IKE.** Install IKE separately and configure its conversion and turn controls before using PBEM or LLM-opponent modes.

**Setup instructions:** [Setup Guide](SETUP.md).
