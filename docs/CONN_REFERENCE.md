# CONN Reference

[Back to overview](../README.md) · [Setup Guide](SETUP.md) · [Using CONN](CONN.md)

The control surface for the CMO LLM Bridge in full: every setting, the
library queries, the safety checks and the files. It replaces the console
window and the separate calibration tool with one application.

```
python conn.py
```

Requires Windows for window control and input, plus `pyautogui`,
`pyperclip` and `Pillow`. The UI itself is Tkinter.

`make_conn_shortcut.bat` puts a CONN shortcut with the CONN icon on the
Desktop and in the Start menu; it opens CONN without a console window.
`CONN.pyw` does the same when double-clicked. A startup error is shown in a
message box and written to `conn_startup_error.txt`.

---

## 1. Live input

CONN always runs live: Start clicks, types and pastes on the real screen.
There is no dry run mode (removed Dec 2026). Global abort is `ctrl+alt+x`.
Hover help is off by default; turn it on with **Show help when hovering over a
control** on the Settings tab.

---

## 2. Modes

| Mode | Who acts | Needs IKE |
|---|---|---|
| Scenario Development | The LLM designs, deploys, tests, refines, reports | no |
| Normal Play | you play, CONN only monitors and never injects | no |
| Player vs LLM | you hold one side, a commander agent holds the other | yes |
| LLM vs LLM | two commander agents alternate under an arbiter | yes |
| Head to Head PBEM | turns arrive and leave as .save files | yes |

All four play modes share one turn state machine:

```
AWAIT_TURN -> SITREP -> ORDERS -> ARBITER -> INJECT -> END_TURN -> HANDOFF
```

Only the source of the orders changes. Human turns hold at a gate until you
press Step, so nothing advances while you are still giving orders.

Commander profiles live on the Play tab: objectives, rules of engagement,
persona and an order budget per turn. Each LLM turn starts with a read-only
SITREP script so the commander reasons from console output rather than from
assumptions.

---

## 3. Calibration

Anchors are stored inside a window, not on the screen:

```json
"cmo_execute": {"window": "cmo_lua", "mode": "px", "corner": "tr", "dx": 200, "dy": 400}
"cmo_lua_input": {"window": "cmo_lua", "mode": "frac", "dx": 0.25, "dy": 0.60}
```

- `frac` scales with the window and suits fields and content areas
- `px` holds a fixed offset from a corner and suits toolbar and edge buttons

Capture picks the mode for you: a point within 160 px of an edge becomes `px`,
anything else becomes `frac`. Move or resize a window and every target follows
it, so there is nothing to recalibrate and nothing to keep in sync manually.
The Calibration tab updates live because CONN listens for window location
changes through `SetWinEventHook`, with polling as a fallback.

The Calibration tab lists the twelve points in the order a run uses them,
with what each one is:

| # | Anchor | What it is |
|---|---|---|
| 1 | llm_scroll_bottom | LLM jump-to-bottom button (clicked after the 2 Page Downs, before the Copy click) |
| 2 | llm_code_copy | LLM code block Copy button |
| 3 | cmo_lua_input | Lua console input |
| 4 | cmo_execute | Lua console Run |
| 5 | cmo_output_area | Lua console output |
| 6 | llm_input | LLM input box |
| 7 | llm_submit | LLM Send |
| 8 | llm_attach_button | LLM + (upload) button |
| 9 | llm_attach_menu | LLM "Upload from device" menu entry |
| 10 | file_dialog_filename | File dialog File name field |
| 11 | file_dialog_open | File dialog Open button |
| 12 | cmo_play_pause | CMO play / pause button (one toggle) |

Points 8 to 11 are used only when `io.attach_method` is `anchors`. Time
compression, the popup OK and Cancel buttons and scenario start, reset and
reload are not calibrated or clicked (removed Dec 2026). An older config's
separate play and pause points are folded into `cmo_play_pause` on load,
keeping your point. The retired points are dropped.

Buttons on that tab:

- **Capture point** countdown capture, the same mechanism as the old tool
- **Test click** clicks one anchor so you can confirm it lands
- **Rebind window** moves an anchor to a different window, keeping the point
- **Show overlay** a click-through overlay drawing every window outline and
  every anchor crosshair on the live desktop
- **Import legacy coordinates** converts the old absolute block, using the
  windows as currently arranged
- **Write absolute back** resolves anchors to absolute points and writes them
  into `coordinates`, so the original command-line bridge still runs

---

## 4. Layouts

Profiles store each window as fractions of the virtual desktop, so the
reference arrangement reproduces at any resolution. Two ship by default:

- `scenario_dev` the arrangement in the screenshot: browser upper left, Lua
  console lower left, CMO on the right, CONN in the slot where the bridge
  console used to be
- `play` CMO wide with CONN as a strip on the right

Capture current saves what is on screen now, keyed to the display topology, so
a docked setup and a laptop-only setup do not overwrite each other. Reserve
space shrinks every window away from one edge and puts CONN in the band.

Apply Layout also runs automatically at the start of a run when the checkbox on
the Mission tab is set.

---

## 4b. The cycle

Every screen action resolves through an anchor, so the calibration file is the
only place a click position is defined. The order matches the marks:

| Step | Anchor | Action |
|---|---|---|
| 1 | llm_code_copy | copy the reply |
| 2 | cmo_lua_input | paste into the Lua console |
| 3 | cmo_execute | run |
| 4 | cmo_output_area | read the result pane |
| 5 | llm_input | paste the output back |
| 6 | llm_submit | submit |

A run refuses to start when any of the six does not resolve, naming each one.
The monitor logs each step as it happens.

The exact clicks and keys of one cycle, checked by `test_click_order` in
`tests_conn_smoke.py` against a simulated screen:

| Part | Clicks and keys |
|---|---|
| Send the prompt | `llm_input`, Ctrl+A, Delete, Ctrl+V, `llm_submit` |
| Oversized prompt (Ctrl+U route) | `llm_input`, Ctrl+A, Delete, `llm_input`, Ctrl+U, file name (Ctrl+V or `file_dialog_filename`), Enter or `file_dialog_open`, `llm_input`, Ctrl+V (pointer line), `llm_submit` |
| Oversized prompt (anchors route) | `llm_attach_button`, `llm_attach_menu`, `file_dialog_filename`, Ctrl+V, `file_dialog_open`, then the pointer line and `llm_submit` |
| Copy the reply | `llm_code_copy` (focus), Page Down x2, `llm_scroll_bottom`, `llm_code_copy` (Copy) |
| Agent guard | `llm_code_copy` (focus), Ctrl+A, Ctrl+C (reads the page; nothing runs if it stops) |
| Run the Lua | `cmo_lua_input`, Ctrl+A, Delete, Ctrl+V, `cmo_execute` |
| Read the result | `cmo_output_area`, Ctrl+A, Ctrl+C (repeated until the END marker) |
| Test window (RUNFOR) | `cmo_play_pause` (play), wait, `cmo_play_pause` (pause), read the result again |

Step 1 has its own short sequence before the copy button is clicked:

1. click into the reply area (`llm_code_copy`) so the keys reach the chat
2. Page Down `timing.llm_scroll_page_downs` times (2 by default)
3. click `llm_scroll_bottom`, the chat page's own scroll-to-bottom button,
   then wait `timing.llm_scroll_bottom_settle_seconds`
4. click the copy button

`llm_scroll_bottom` is optional and ships unset. Calibrate it on the
Calibration tab (it is listed with the other anchors) by pointing at the down
arrow the LLM web page shows over the conversation when the view is not at the
bottom. Unset, step 3 is skipped and the copy relies on Page Down alone.
Preflight shows whether it is calibrated.

Injected code is wrapped in `CONN_BEGIN:<token>` and `CONN_END:<token>` prints.
Step 4 then re-reads the pane until the END marker appears rather than waiting
a fixed number of seconds, and returns only the slice between the two markers,
so an accumulating pane never feeds an old run's output back into the loop.
Timeout and poll interval are on the Settings tab.

If the console's **Echo input script on result text** box is ticked, tick the
matching box on the Settings tab and the echo is stripped from the reading. The
default assumes it is off.

## 4b2. Sim directives

A reply may carry one `BRIDGE_CONTROL:` line to drive the simulation, e.g.
`BRIDGE_CONTROL: PLAY; RUNFOR=900`. Ops are PLAY, PAUSE and RUNFOR=seconds.
Time compression is yours: set it by hand in CMO and enter the same value as
**Your time compression** on the Settings tab, which CONN uses only to size
the wait (sim seconds divided by compression). COMPRESS, RESET and RELOAD are
logged and ignored. Semicolons, commas and pipes
all separate ops, and the line is recognised inside a Lua print, with quotes
and parens stripped from the values. A malformed op is logged and skipped:
directive handling can never end a run.

In a TEST or RETEST stage with no window of its own, CONN runs a test window
after the script. It does not when the reply holds the clock:
`BRIDGE_CONTROL: PAUSE` on its own (no PLAY or RUNFOR), or a printed
`TEST_GATE: CLOSED` or `BUILD_COMPLETE: false` from a build that is not ready
to run. The log then says the automatic test window was skipped.

## 4c. When a run stops

A run keeps working until one of these is true:

| Ending | Trigger |
|---|---|
| Request fulfilled | `BRIDGE_DONE:<summary>` printed, or the stage reaches DONE |
| Needs you | `BRIDGE_HALT:<what is needed>` printed by the model |
| No progress | N consecutive failing cycles (default 8) |
| Stuck in a loop | the same fault N cycles running (default 3) |
| No usable reply | the copy could not be salvaged after the retry attempts |
| Cycle budget | the backstop, default 500 |
| You | Abort, or ctrl+alt+x |

A failed script is **not** an ending. It becomes a FIX_ERRORS repair cycle:
the error text, or the local rejection reason when the script never reached
CMO, goes back with an instruction to diagnose, change approach and carry on
with the original request. Only a model that genuinely cannot proceed prints
BRIDGE_HALT, and the reason is shown in the log and in the session report.

The failure verdict for a cycle comes from the console alone: an error line
alongside a console-printed forward state is progress with a cosmetic fault
and does not tick the stop counters, while an error with no console state
line means the script died before its final print and routes to FIX_ERRORS
regardless of what the code declared. Sim directives are applied after the
script's output has been read, and a directive-run window replaces the TEST stage's default window instead
of stacking on it.

`BRIDGE_HALT` and `BRIDGE_DONE` are read **only from console output**, never
from the reply's code. A generated script legitimately carries the token
inside a guard branch that never executes, and reading it there stops runs
that would have succeeded.

Faults are fingerprinted so the loop can tell repetition from progress. GUIDs,
numbers and quoted names are stripped, so the same fault reported against
different units collapses to one signature and trips the repeat rule, while a
new fault resets the counters. All three limits are on the Settings tab.

## 4d. Failure containment

Every external step in the loop, the copy, the injection, the result read,
the test window, the submit and the opening submit, runs through a guard that
turns an exception into a logged failure. A cycle that raises anywhere else is
caught by the cycle guard, counted as a failure, and fed back to the model as
a BRIDGE_FAULT repair cycle. Clipboard, attach, payload-file and session
writes are individually contained, and the RAG is optional context rather than
a dependency.

The consequence is that only the endings in 4c stop a run. Nothing in the
screen layer, the parser or the disk layer can end one. This is verified by a
chaos test that breaks each step in turn and requires the run to keep cycling
and terminate with a stated reason.

## 5. Process monitor

The narrow panel that replaces the bridge console window. It appears as a tab
and can be undocked as an always-on-top strip.

- the stage the run is in now, amber while it is repairing (FIX), and the
  path the run has taken so far, for example
  `DESIGN c0 > DEPLOY c1 > FIX c2 x2 > DEPLOY c4 > TEST c5`. cN is the cycle a
  stage started in and xN the number of cycles it ran in a row. The loop does
  not run left to right (the LLM's state line picks each next stage), so the
  panel no longer shows a fixed row of every stage
- failing cycles in a row, the retrieval level (L0 to L3, section 6c) and the
  query-only replies answered in this cycle
- cycle, turn, side, error and retry counters
- live phase timer with a bar, so a stall is visible against the wall cap
- last Lua sent and last CMO output, truncated with expand
- RAG hits for the current step
- Pause, Step, Abort
- filtered log tail

The engine runs on a worker thread and only pushes events onto a queue, so a
sixty second wait never freezes the window.

---

## 6. IKE finalization

Conversion cannot be undone, so the sequence is fixed:

1. copy the master to `SNAPSHOTS/name_vNN_preIKE.scen`
2. set the master read-only for the duration
3. create a working copy and convert only that
4. inject the IKE conversion Lua, then answer its popups in CMO
5. save with **Save As**, then press Verify

Verify confirms the file exists and is non-empty, then writes a sidecar
`.ike.json` recording source, snapshot, time, sides, turn length and a hash.
The confirmation dialog names both input and output paths before anything
runs. IKE is musurca's project and is not bundled: point
`ike.ike_conversion_lua_path` at the conversion Lua from the Scenario Author
Pack.

---

## 6b. Knowledge pack

`knowledge_pack/` holds the v4 bridge knowledge set in its entirety, plus the
SQLite DBID extractor under `knowledge_pack/dbid_extractor/`. It is wired in,
not just stored:

- **RAG.** The v4 master reference, the operating prompt and the terminal
  protocol are chunked into the retrieval corpus, and the lookup layer builds
  from the pack's CSV. The indexes in `rag_index/` are built on first use
  (about a minute) and rebuilt when a source changes; rebuild any time with
  `python cmo_rag.py --build`. The large DB3000 tables are read straight from
  `data/CMO_DB515_FINAL_LOOKUP_LIBRARY.zip`; a table unpacked in
  `knowledge_pack/db515/` (or written there by the scanner's
  `--update-bridge`) takes precedence.
- **API symbol guard.** Every payload, generated or built in, is scanned for
  CMO-looking identifiers (`ScenEdit_*`, `VP_*`, `Tool_*`, `UI_*`, `World_*`,
  `Command_*`, `Exporter_*` and the bare scenario calls) against
  `cmo_known_api_index.json` before injection. Unknown names block the
  injection and the reprint request tells the LLM exactly which calls to fix.
  `safety.api_extra_symbols` extends the index for symbols your build exposes
  that the pack predates. `safety.api_soft_symbols` downgrades named symbols
  to a warning.
- **Environment symbols.** `knowledge_pack/cmo_environment_symbols.json`
  carries the symbols confirmed present in your own build, harvested from the
  console environment dump, merged into the guard alongside the pack index.
  The guard also learns automatically whenever a run's output contains a
  globals dump, and Settings has an "Import environment dump" button for
  pasting one in by hand.
- **Console suppression.** Any line calling `Tool_EmulateNoConsole(true)` is
  commented out before injection, including in the pack's own inspect payload.
  That call silences every print until it is switched back off, which returns
  an empty result pane and starves the loop. The matching `(false)` call is
  left alone. Toggle with `safety.neutralize_console_suppression`.
- **State line reading.** The runtime console output decides the next stage,
  with the reply's code only as a fallback, and the LAST declaration wins
  rather than the first. A script that prints the line from an early-exit
  branch no longer sends the loop to that branch's state. A near-empty result
  pane is logged as its own warning instead of being read as a verdict.
- **Copy retry order.** An empty clipboard first gets one local re-scroll and
  re-click, since a moving copy control is the usual cause. Only a copy that
  is present but invalid goes to a chat reprint, and the reprint names the
  rejection reason.
- **Prompt contract.** The cycle prompt now carries the environment facts the
  hard way taught: the API is callable userdata, so `type(x) == "function"`
  probes are wrong, even for `print`; `rawget`, `load`, `require` and `io` may
  be nil; `VP_GetSides` returns Side wrappers, not strings;
  `ScenEdit_GetSides` and `ScenEdit_GetUnits` do not exist; failures print
  `CMO_ERROR|FUNCTION=|NUMBER=|MESSAGE=` from `_errfnc_`, `_errnum_` and
  `_errmsg_`.
- **AUDIT opening stage.** The Mission tab has an opening-stage selector.
  AUDIT injects the pack's known-good `CMO_BRIDGE_INSPECT.lua` directly, with
  no generation involved, then hands the console dump plus your request to the
  EVALUATE stage. Reviewing a loaded scenario no longer starts with a DESIGN
  instruction that wants to build a blank one.
- **DBID discipline.** Unit creation should use DBIDs from the extractor
  output against your own CMO database, per
  `knowledge_pack/dbid_extractor/cmo_sqlite_extraction_guide.md`. The prompt
  contract forbids guessed DBIDs and loadout IDs.

## 6c. Library queries, lesson status and stall-aware retrieval

**On-demand queries.** The LLM asks the local library for exactly what it
needs instead of guessing, one line per query inside its Lua block:

```lua
-- BRIDGE_QUERY: API ScenEdit_SetUnit
-- BRIDGE_QUERY: PROPS Unit
-- BRIDGE_QUERY: DB Su-24 country=Syria active=2016
-- BRIDGE_QUERY: LOADOUTS 4693
```

A reply that holds nothing but query lines is answered at once: nothing is
injected into CMO, no console turn is spent (on the recreational console that
saves the 30 second script interval too) and no failure is counted. The answer
goes back with a reminder of the unchanged stage task. `bridge.max_query_rounds`
(4) caps query-only replies per cycle; after that the LLM is told to write the
code. Query lines next to code are answered before the run and the answers
ride with the next prompt; they are stripped from the script, so a symbol
named in a query never trips the API guard. `BRIDGE_LOOKUP: <name>` still
works as a DB query. A query repeated within two cycles is pointed back at
the earlier answer unless it ends with `again`.

| Kind | Answers with |
|---|---|
| `API <symbol>[, <symbol>] [full]` | catalog category, documented signature, parameter table type and its fields, return value, the full reference notes, calls that already ran cleanly on this build, lessons that name the symbol, examples; or NOT IN THE LOCAL INDEX with the nearest known names. Pro-only, confirmed-present and confirmed-absent are flagged |
| `SIG <symbol>` | the one-line signature |
| `PROPS <wrapper>` | wrapper properties and methods (Unit, Contact, Mission, Side, ...), the getters that return it, property writes seen in clean runs, writability rules |
| `PARAMS <selector or symbol>` | parameter table fields (NewUnit, UnitSelector, DoctrineSelector, ...) |
| `ENUM <type>` | accepted values (Altitude, WCS, Awareness, CargoType, ...) |
| `EXAMPLES <symbol>` | every example that calls it, validated calls first |
| `RECIPE <topic>`, `SEARCH <text>` | recipes, or the whole library ranked |
| `LESSONS <topic> [status=]` | lessons with their status |
| `SYMBOLS <prefix or category>` | known symbols, for example `SYMBOLS Missions` |
| `DB <name> [type= country= service= year= active= match= hyp= dep= page=]` | v515 catalog rows with DBID, operator country, service, years and flags |
| `DBID <dbid>` or `DBID Aircraft:5456` | reverse lookup; DBIDs are per type, so one row per type |
| `LOADOUTS <aircraft dbid> [role=]` | the complete loadout inventory with weapons and quantities |
| `LOADOUT <loadout dbid>` | one loadout and every airframe that carries it |
| `COUNTRIES [text]`, `SERVICES [text]` | operator names as the database spells them |

DB name matching runs exact, then partial (every word a prefix of a name word,
so `F-16` finds `F-16C Blk 30 Falcon`), then relaxed (most words present),
then fuzzy, and says which one hit. `country=` matches whole words, so `Niger`
does not return Nigeria and `korea` returns both Koreas; `US`, `USA`, `UK`,
`USSR`, `PRC`, `ROK` and `DPRK` are understood. `year=` filters the
introduction (commissioning) year: `1990`, `1985-1995`, `<=1990`, `>2000`.
`active=2016` keeps platforms in service that year. Results page at
`bridge.query_page_size` (40) and say how many more there are. Loadout
inventories are never paged or clipped; mission profiles print once as P1,
P2 and are referenced per loadout. With three or fewer aircraft on a DB page
their inventories come with it.

**Lesson status.** Every lesson is `verified`, `hypothesis` (shown as
UNTESTED) or `disproven` (shown as KNOWN FALSE):

- `RAG_VERIFIED: <finding>` counts only when the line reaches the console. A
  verification print inside a branch that never ran is stored as a hypothesis.
- `RAG_HYPOTHESIS: <claim>`, `RAG_NOTE:`, `LESSON:` and `rag_*` keystore
  writes are untested claims.
- `RAG_DISPROVEN: <claim or lesson id> because <evidence>` retracts one; it
  too must reach the console.
- Every lesson carries an id (`L-` learned, `C-` curated file, `F-` operator
  note) shown in retrieval, so `RAG_VERIFIED: L-1a2b3c4d` promotes and
  `RAG_DISPROVEN: C-1a2b3c4d because ...` retracts a curated lesson without
  editing the pack file.
- The same claim in other words is promoted or retracted in place. A verified
  claim that contradicts an untested one retires it, and the two are linked.
- An untested lesson that was in the prompt of a cycle that then failed on a
  symbol it names is marked contested and ranks lower. Its status does not
  change.
- Known-false lessons are never served as lessons, only as a short KNOWN FALSE
  list so the same mistake is not retried.
- Lessons from before this version migrate to UNTESTED on first load; the old
  file is kept as `lessons.jsonl.pre_status.bak`. Copy `rag_index/lessons.jsonl`
  and `rag_index/feedback.jsonl` from the old install to keep them.

Command line: `python cmo_rag.py --lessons [--status hypothesis]`,
`--verify <id>`, `--disprove <id> --reason "..."`, `--hypothesis <id>`.

**Validated calls.** Every CMO call in a script that ran with no error is kept
in `rag_index/validated_calls.jsonl` and shown first in the API reference for
that function, as VALIDATED ON THIS BUILD.

**Exact before loose.** A prompt leads with the full API reference for the
symbols named by the last error, then lessons, then a one-line signature for
every function the chosen recipes call, then the recipes and notes. A query
that names a symbol ranks that symbol's own section first, and an error
message quoted in the output (`MESSAGE=missing mission sub-type`) pulls the
lesson that quotes the same words. The stage instructions themselves are kept
out of the search, so generic words such as "failed" do not match every
lesson.

**No resending.** A recipe, note or lesson sent within
`bridge.rag_resend_after_cycles` (6), or an API block within
`bridge.rag_api_resend_after_cycles` (3), is not sent again; it is listed by
title, and an item already sent that quotes the current error is shown as the
passage alone. A new run starts with nothing marked as sent.

**Stall-aware retrieval.** Failing cycles in a row raise the level:

| Level | After | What changes |
|---|---|---|
| 0 NORMAL | | task-driven retrieval |
| 1 REFINE | `rag_stall_after` (2) | focus on the failing symbols and fields; examples instead of the reference already sent; everything the failing streak received is dropped and replaced by the next relevant material; the STALL NOTICE points back at the best items already sent |
| 2 BROADEN | `rag_broaden_after` (3) | adds the failing symbol's catalog family, more recipes and notes, known-false lessons |
| 3 WIDE | `rag_wide_after` (5) | also lists the call shapes that already failed and asks for another documented route, or BRIDGE_HALT |

Two prompts in a row with nearly the same context also raise the level. A
clean cycle resets it. Replacement material must clear a relevance floor, so
a stall does not fill the prompt with unrelated text.

**Knowledge base audit.** `python cmo_rag.py --audit`, and the Knowledge base
line on the Preflight tab, check every knowledge file, that all 306 sections
and 194 code blocks of the v3 unified library are indexed, that the lookup
layer holds every CSV row, and report the API, catalog and lesson counts. An
index older than any of its source files is rebuilt when CONN starts.

## 7. Safety

- **Lua syntax check** before every injection. Comments, strings and long
  brackets are skipped, then bracket and block balance are checked, which
  catches truncated pastes before they cost a cycle.
- **Editor lock** in play modes. Calls such as `ScenEdit_AddUnit` are refused
  while a game is running. The list is editable in the config.
- **Side lock** refuses orders that name the side that is not on the clock.
- **Arbiter** runs both checks plus an order budget before any LLM orders are
  injected.
- **Clipboard guard** saves and restores your clipboard around every copy and
  paste.
- **Large payloads** over the configured limit are written to the IN folder and
  a short pointer is pasted instead, since long pastes arrive empty.
- **Copy method.** The default clicks the code block's own Copy control and
  reads the clipboard. Ctrl+A in a browser selects the whole page, so the
  older select-all path returns the prompt and page furniture instead of the
  reply. `bridge.copy_method` accepts `button` or `select_all`.
- **Copy validation.** A copy is rejected when it is empty, carries the bridge
  contract header, repeats the prompt just sent, contains no Lua, or fails the
  syntax check. Each rejection asks for a reprint and retries up to
  `timing.llm_copy_retry_attempts` rather than ending the run.
- **Scroll before copy.** Each copy attempt sends Page Down twice into the
  reply area first, because the code block's copy control is only rendered
  once the reply is scrolled into view. Count and per-press pause are on the
  Settings tab (`timing.llm_scroll_page_downs`,
  `timing.llm_scroll_pause_seconds`); zero disables it.
- **Oversized prompts become attachments.** The size check runs before any
  paste. Over the limit, the prompt is written to the IN folder and attached
  to the conversation: the default `ctrl_u` route focuses the input, sends the
  browser's attach shortcut, pastes the path into the file dialog's filename
  field and presses Enter, then pastes a short handoff note telling the model
  to read the attachment as the cycle's prompt. No new calibration needed. For
  a browser without the shortcut, set `io.attach_method` to `anchors` and
  calibrate `llm_attach_button`, `llm_attach_menu` and optionally
  `file_dialog_filename` and `file_dialog_open` on the Calibration tab. If the
  attach route is unusable the prompt is chunk-pasted instead, several
  sequential pastes into the same input, and nothing is ever handed over as a
  bare file path, which the browser model cannot read. This is also the path
  large scenario-state dumps ride during play, so a big order of battle
  reaches the model whole.
- **Global abort** on `ctrl+alt+x`, registered system wide so it works while
  CMO has focus. Escape works when CONN has focus.
- **Agent guard** (ported from the Silent Night bridge). After each code copy
  CONN copies the whole LLM page, keeps only the latest reply before its code
  block (after the prompt it just pasted or the previous accepted code) and
  drops every line the bridge itself put on the page. It then matches the
  reply line by line against `agent_guard.markers` (regular expressions for
  launching agents or subagents, background subtasks, spawned processes and
  "Ran N commands" style code-execution labels). A line that only tells the
  model not to use agents does not count. On a match the code block is not
  run: CONN pastes a stop note (`CMO_LLM_BRIDGE_STOPPED:
  AGENT_OR_SUB_PROCESS_USE_DETECTED`) telling the model to work directly and
  use `BRIDGE_QUERY` lines, shows a message box, logs the evidence, writes
  `agent_guard_stops.jsonl` and `agent_guard_last_region.txt` in the session
  folder and ends the run. When the reply cannot be located on the page the
  check is skipped and logged rather than guessed. The bridge contract states
  the same rule (`EXECUTION: NO_AGENTS,SUBAGENTS,...`) so the model knows it
  in advance. Commander turns in the play modes run the same check. Settings:
  `agent_guard.enabled`, `message_box`, `save_region`, `fallback_chars` (0 =
  skip when the reply start is not found), `stop_on_web_search` (off) and
  `markers`; Settings tab checkbox.
- **Lua sub-process blocker.** Any payload that references `os.execute`,
  `io.popen`, `os.remove`, `os.rename`, `os.exit`, `package.loadlib` or
  `os.tmpname` (also as a value or by indexed access such as `os["execute"]`)
  is refused at copy validation and again at injection, in every mode.
  Mentions inside comments and strings are allowed; `os.time` and `os.date`
  are unaffected. `safety.block_lua_subprocess`; Settings tab checkbox.

---

## 8. Preflight

Run before any mode starts and available on its own tab: Windows host,
dependencies, each tracked window, core anchors resolving (the six cycle
points and `cmo_play_pause`), folders writable, IKE paths for the modes that
need them, RAG index. Missing folders have a
Create button on the row. Blocking failures ask before the run starts.

---

## 9. Sessions

Every run writes a folder under `SESSIONS`:

```
events.jsonl     event stream
transcript.md    prompts, replies and console output in order
scripts/         each deployed Lua block, numbered
diff.md          unified diff between successive deployed scripts
report.md        exported summary
```

---

## 10. Files

```
conn.py               launcher (conn_ui.py is the same)
conn/app.py           the window: tabs, header, event pump
conn/engine.py        actuator plus the design loop
conn/turnengine.py    the four play modes on one turn state machine
conn/agents.py        commander profiles and order prompts
conn/agentguard.py    agent guard and Lua sub-process blocker
conn/winmgr.py        window discovery, geometry, live change hook
conn/anchors.py       window-relative targets and legacy migration
conn/layouts.py       arrangement profiles
conn/overlay.py       click-through calibration overlay
conn/monitor.py       the process monitor panel
conn/preflight.py     go / no-go checks
conn/luacheck.py      syntax check and call blocklist
conn/clipio.py        clipboard guard and large payload routing
conn/ike.py           snapshot, lock, convert, verify, sidecar
conn/session.py       logging, transcript, diff, export
conn/theme.py         palette and DPI-scaled sizes (table rows, check boxes)
conn/assets/          CONN icon (.ico with ten sizes, PNGs) and draw_icon.py
conn/hotkeys.py       global abort hotkey
conn/config.py        one config file, legacy keys preserved
cmo_rag.py            retrieval facade, query answering, audit, CLI
cmo_rag_api.py        exact API reference by symbol, wrappers, selectors, enums
cmo_rag_db.py         DB3000 v515 catalog search, reverse lookup, loadouts
cmo_rag_lessons.py    lesson store with verified / hypothesis / disproven
cmo_rag_query.py      BRIDGE_QUERY parsing and the retrieval planner
tests_conn_smoke.py   headless smoke tests
CONN.pyw              double-click launcher without a console window
make_conn_shortcut.*  Desktop and Start menu shortcut with the CONN icon
```

---

## 11. Confirm on your end

These cannot be executed in the environment where this was written:

- `SetWindowPos` against the CMO window. Some builds run borderless
  fullscreen and ignore position requests. If CMO will not move, run it
  windowed.
- `SetWinEventHook` behaviour under your DPI setup. If live tracking looks
  slow, set `ui.use_winevent_hook` to false to use polling.
- `RegisterHotKey` for `ctrl+alt+x`. Another application may already own it.
- Every anchor. None ships calibrated; capture and test click each one on
  your own screen before the first live run.
- The IKE conversion Lua path and its popup sequence.
- The `llm_scroll_bottom` anchor. The chat page shows its scroll-to-bottom
  button only when the view is not already at the bottom; when hidden, the
  click lands on the conversation itself. Test click it with a long reply
  scrolled up.
- The agent guard markers. They were written from Silent Night's list and
  the wording chat pages commonly use; if your chat page labels agent or tool
  activity differently, add a pattern under `agent_guard.markers`. A false
  stop shows the matching line in the log and in
  `agent_guard_last_region.txt`.
- The shortcut maker (`make_conn_shortcut.bat`) and the taskbar icon. It
  looks for the py launcher (`pyw.exe`), then `pythonw.exe` on PATH.
- `cmo_play_pause`: an older config's play point is kept on migration.
  Test click it once.
- The LLM window match. `windows.llm.title_regex` ships blank, which takes
  the largest browser window. With more than one browser window open, put
  part of the chat tab's title in Settings > Windows.
