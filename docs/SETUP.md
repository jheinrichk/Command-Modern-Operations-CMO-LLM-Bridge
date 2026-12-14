# Setup Guide

[Back to overview](../README.md) · [Using CONN](CONN.md) · [CONN Reference](CONN_REFERENCE.md)

CONN controls a **visible LLM chat window** and **CMO's Lua Script Console** through calibrated desktop actions. This guide goes from a fresh install to a first saved scenario. It assumes you have used Windows but not CMO's Lua console.

## 1. What you need

- A Windows PC with Command: Modern Operations.
- An account on an LLM chat website, open in Edge, Chrome, Firefox or Brave. No API key is needed.
- Python 3.10 or later from python.org. In the installer, tick **Add python.exe to PATH** and keep the **py launcher** option on. Tkinter comes with it.
- This project, extracted somewhere you can write to (for example your Documents folder, not `Program Files`).

## 2. Install and launch

Open PowerShell in the extracted project folder:

```powershell
python -m pip install -r requirements.txt
python conn.py
```

To get a shortcut, double-click `make_conn_shortcut.bat`. It puts **CONN** on the Desktop and in the Start menu with the CONN icon and opens it without a console window. Run it again if you move the folder.

## 3. Match the database to your CMO

The project includes the DB3000 v515 catalog (its large tables stay compressed in `data/`). CMO updates move scenarios to newer databases. Update the catalog now and again after each database update:

```powershell
python knowledge_pack\db515\cmo_db515_stage4_scanner.py --update-bridge
python cmo_rag.py --build
```

The scanner finds the newest `DB3K_*.db3` under your Steam and Matrix Games folders, keeps the previous catalog in `knowledge_pack\db515\_previous_DB3K_515\` and writes the new one. If it cannot find the database, give its path after `--update-bridge`. `python cmo_rag.py --audit` shows which database the catalog holds.

## 4. Prepare CMO

1. Start CMO in a window (not fullscreen) so CONN can place it.
2. Open a new, blank scenario in the scenario editor on the newest database. To work on an existing scenario, open a copy of it.
3. Open the Lua console from the editor menus. Untick **Echo input script on result text**.
4. Leave the clock paused. Set the time compression you want by hand; CONN never changes it. Enter the same number as **Your time compression** on CONN's Settings tab.

Confirm on your end: the menu names for the blank scenario and the Lua console differ between CMO versions.

## 5. Prepare the LLM chat

1. Open a new conversation.
2. Turn off agent, tool or "deep research" modes if the site has them. CONN's agent guard stops a run when the reply shows agents or sub-processes.
3. You do not need to type anything. CONN pastes its own instructions with the first prompt.

## 6. Identify and arrange the windows

In **Layout → Refresh windows**, confirm that `llm`, `cmo`, `cmo_lua` and `conn` each name the right window. The chat is found as the largest browser window; if you have more than one browser window open, put part of the chat tab's title in **Settings → Windows**.

Choose the `scenario_dev` layout and press **Apply Layout** (chat upper left, Lua console lower left, CMO on the right). You can also arrange the windows yourself and use **Capture current** to save the arrangement.

## 7. Calibrate the targets

Nothing is calibrated in advance. In **Calibration**, the points are listed in the order a run uses them. For each row: select it, press **Capture point**, hold the pointer over the control before the countdown ends, then press **Test click**. The points are stored relative to their windows, so moving a window does not break them.

| # | Anchor | Point to |
| --- | --- | --- |
| 1 | `llm_scroll_bottom` | The chat page's jump-to-bottom arrow (scroll up a long reply so it appears). Clicked after two Page Downs and before the Copy click. Optional |
| 2 | `llm_code_copy` | Copy button of a visible Lua code block in chat |
| 3 | `cmo_lua_input` | Lua console script input pane |
| 4 | `cmo_execute` | Lua console Execute/Run button |
| 5 | `cmo_output_area` | Lua console results pane |
| 6 | `llm_input` | Chat message box |
| 7 | `llm_submit` | Chat Send button |
| 8 | `llm_attach_button` | Chat + (upload) button |
| 9 | `llm_attach_menu` | "Upload from device" in that menu |
| 10 | `file_dialog_filename` | File name box in Windows' file dialog |
| 11 | `file_dialog_open` | Open button in that dialog |
| 12 | `cmo_play_pause` | CMO's play/pause button (one toggle) |

Points 2 to 7 and 12 are required. Points 8 to 11 are used only when **Oversize route** on the Settings tab is `anchors`. The default `ctrl_u` route opens the upload dialog with a key shortcut; long prompts can also go in chunks. Use **Show overlay** to confirm the positions, then **Save**.

![Calibration help in CONN](images/conn-calibration-tooltip.png)

Help boxes like the one above appear when **Show help when hovering over a control** is on (Settings tab; off by default).

## 8. Check, then run

1. Run **Preflight → Run checks** and resolve blocking findings.
2. On the **Mission** tab, write a small first request, for example: *A two-hour surface action in the Strait of Hormuz: a US destroyer pair escorting a tanker against six Iranian fast attack craft. The US side is the player. Score sinkings for both sides.*
3. Leave **Opening stage** on DESIGN and press **Start**. CONN runs live.
4. Watch the **Monitor**. Each cycle the LLM writes a Lua script, CONN runs it in the console, copies the output back and asks for the next step.
5. Use **Pause**, **Step** or **Abort**. The global abort shortcut is **Ctrl+Alt+X**.

For a scenario that is already loaded, the **AUDIT** opening stage reads it out of CMO first and lets the LLM evaluate it. **PLAYTEST** lets the LLM play a side.

## 9. Finish the scenario in CMO

The LLM cannot do these:

1. Paste the scenario description and each side briefing with **Edit HTML**, each under 30,000 characters. Ask the LLM for the HTML if it did not give it.
2. In Scenario Features, keep magazines limited and terrain type not Advanced. Mobile units (artillery, launchers, drone teams) should not be autodetectable.
3. **File → Save As.** Then playtest each side.

The [Scenario Design Checklist](SCENARIO_DESIGN_CHECKLIST.md) and the [Election Day Surprise example](../examples/Election%20Day%20Surprise/README.md) show what a finished build covers.

## If something moves or fails

| What you see | What to do |
| --- | --- |
| Wrong window found | Check the window titles and **Settings → Windows**, then **Refresh windows** |
| Wrong click | Recapture the anchor and use **Test click**. Recalibrate after changes to display scaling, browser zoom or the chat layout |
| The copy is empty or the prompt comes back instead of code | Calibrate `llm_code_copy` on the Copy button itself and `llm_scroll_bottom` on the down arrow; raise **Page Downs before copy** |
| The output is empty | Untick **Echo input script on result text** and recalibrate `cmo_output_area` |
| The clock does not move | Test click `cmo_play_pause`; Space is the alternative |
| AGENT GUARD stop | The chat ran agents or tools. Turn those modes off and start again |
| Lua errors | Read the output on the Monitor and in the saved session. The API guard blocks functions CMO does not have before they run |

[Using CONN](CONN.md) explains the operating modes and workflow.
