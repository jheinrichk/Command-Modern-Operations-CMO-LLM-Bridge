# CMO Bridge Knowledge Pack v4

Use this package as the bridge's local knowledge base.

## Start here
1. Load `CMO_BRIDGE_SYSTEM_PROMPT.txt` as the bridge agent instructions.
2. Make `cmo_bridge_master_reference_v4.md` and `cmo_known_api_index.json` searchable by the LLM.
3. Keep the Lua/CSV lookup files available for exact class-name and type lookup.
4. Generate authoritative DBID/loadout modules from the installed CMO SQLite DB with `build_cmo_dbid_lookups.py`.
5. Run `cmo_lua_command_guard.py` against candidate Lua before sending it to CMO.
6. Use `CMO_BRIDGE_INSPECT.lua` for machine-readable scenario inspection.

## Local command index
174 CMO-specific API symbols were extracted from the existing comprehensive library.

## Remaining database limitation
The included name/type lookup files are not authoritative DBID sources. The SQLite extractor is included so the installed CMO database can become the authoritative local ID source.


## Session knowledge (added 2026-09-07)

`CMO_LUA_SESSION_RAG.md` is what the bridge learned by RUNNING scenarios on
CMO v1.09 / DB3000 v515: 46 findings across doctrine, posture, missions,
movement, events, prompts, time, the API surface, database identifiers and
process. Every entry was observed in play; retractions of wrong hypotheses are
recorded too. The RAG indexes it as `lesson` documents, which outrank the
reference in retrieval because they were seen on this build.

`CMO_PINNED_RULES.txt` is the short subset injected into EVERY cycle regardless
of what the task says. Edit it when a new rule earns its place.

`db515/` carries the corrected v515 catalog: type-namespaced DBIDs with operator
country and service, and the aircraft-to-loadout relation. The engine validates
every unit row in a script against it before injection and reports wrong-nation,
hypothetical, deprecated and unpaired-loadout entries as non-blocking warnings.

The bridge learns as it runs, and every lesson carries a status: verified,
untested or known false. A `RAG_VERIFIED: ...` or `RAG_DISPROVEN: ...` line
counts only when it reaches the console output; the same line seen only in the
code is stored as untested. `RAG_NOTE: ...` and
`ScenEdit_SetKeyValue("rag_...", "...")` writes are stored as untested until a
run confirms them. Untested lessons that keep showing up in failing cycles are
marked contested; a known-false lesson stays in the store as a warning and
retires the claim it contradicts. Lessons are kept in
`rag_index/lessons.jsonl` and are retrievable in the next cycle. Duplicates
are ignored. From the command line:

    python cmo_rag.py --lesson "text" --status hypothesis --tag missions
    python cmo_rag.py --verify L-1a2b3c4d          mark a stored lesson verified
    python cmo_rag.py --disprove C-1a2b3c4d --reason "returns nil on this build"
    python cmo_rag.py --lessons                    list the store with status
    python cmo_rag.py --harvest some_script.lua --output console.txt
    python cmo_rag.py --platform "P-8A Poseidon" --ptype Aircraft
    python cmo_rag.py --validate HORMUZ_2026_BUILD_ALL.lua
    python cmo_rag.py --ask "API ScenEdit_SetUnit"
    python cmo_rag.py --audit

In `CMO_LUA_SESSION_RAG.md` a paragraph that starts with **UNTESTED:** is
indexed as an untested lesson; every other paragraph there is verified.
Section 12 holds the lessons from the Surovikin's Return campaign (builds 5.3
to 5.9S2, Oct to Dec 2026). The section 6 MsgBox entry was corrected: build
1900.20 returns the button name, not 6, 7 or 2.


## DB3000 v515 catalog

`db515/` holds the corrected platform catalog and the scanner. The final lookup
library (the aircraft lookup, every aircraft loadout with its weapons and
weapon totals: 32,368 loadouts, 89,091 weapon rows, the stage 4 summary and the
target aircraft report) stays compressed in
`../data/CMO_DB515_FINAL_LOOKUP_LIBRARY.zip` and is read from there.
`cmo_rag.py --build` indexes it into `rag_index/db515_*.json`, which serve the
`DB`, `DBID`, `LOADOUTS` and `LOADOUT` queries in full, without truncation.

Operator country and service are stored as codes in the extraction. 59 country
codes and 543 service codes have no name in the shipped files, so a search by
those names misses the units that carry them. To refresh the catalog from your
installed database (and name every code):

    python knowledge_pack/db515/cmo_db515_stage4_scanner.py --update-bridge
    python cmo_rag.py --build

The scanner picks the newest `DB3K_*.db3` it finds, keeps the previous files
in `db515/_previous_<version>/` and writes the new tables into `db515/`, where
they take precedence over the archive. Query answers then name the database
(for example DB3000 v519).
