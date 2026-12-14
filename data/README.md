# Complete DB515 lookup library

`CMO_DB515_FINAL_LOOKUP_LIBRARY.zip` is the complete user-supplied archive,
preserved byte for byte. It contains 15 files (230,173,490 uncompressed bytes),
including full aircraft/loadout/weapon CSV and Lua tables and target-aircraft
reports. Keeping the full dataset compressed avoids committing duplicate large
text tables.

The repository keeps the platform catalog (`cmo_platform_lookup_corrected.csv`)
and `README_FINAL.md` unpacked in `knowledge_pack/db515/`. The library reads
every other table it needs straight from this archive: the aircraft loadouts,
the weapons per loadout, the stage 4 summary and the target aircraft report.
No manual extraction is required. A table unpacked into `knowledge_pack/db515/`
takes precedence over its copy here, which is how a catalog refreshed from a
newer CMO database (`cmo_db515_stage4_scanner.py --update-bridge`) replaces
this one. Those local tables are ignored by git.

SHA-256: `6f379b878e1cfdb537e65f56bc07e3e718a2fede3ac7acbd004c3bdb00bf270d`
