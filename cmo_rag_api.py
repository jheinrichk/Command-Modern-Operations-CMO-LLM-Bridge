"""
cmo_rag_api.py  -  exact CMO Lua API reference, keyed by symbol
==============================================================
Stdlib only. Built from the local knowledge pack, never from the network.

Where the TF-IDF index answers "what is loosely related to this text", this
module answers "what exactly is ScenEdit_SetUnit": its catalog category, the
signature(s) the reference documents, the parameter table type, the wrapper it
returns, the full detail notes, every example in the library that calls it,
the call shapes that already ran cleanly on this build, and whether the symbol
is confirmed present, Professional Edition only or confirmed absent.

It also indexes the wrapper (property) library, the selector (parameter
table) library, the data type (enum) library and the table library, so the
LLM can ask for writable properties and accepted values by name.

Sources, in order of authority:
    knowledge_pack/cmo_bridge_master_reference_v4.md   (sections 7 to 12 and
                                                       every code block)
    knowledge_pack/cmo_known_api_index.json            (known symbols)
    knowledge_pack/cmo_environment_symbols.json        (present in this build)
    knowledge_pack/CMO_LUA_SESSION_RAG.md              (confirmed absent)
    lua_unified/snippets/recipe_manifest.json          (recipes)
    rag_index/validated_calls.jsonl                    (runs that succeeded)
"""

import difflib
import hashlib
import json
import os
import re
import time
from pathlib import Path

API_PATTERN = re.compile(
    r"\b(?:ScenEdit_[A-Za-z0-9_]+|VP_[A-Za-z0-9_]+|Tool_[A-Za-z0-9_]+|"
    r"UI_[A-Za-z0-9_]+|World_[A-Za-z0-9_]+|Command_[A-Za-z0-9_]+|"
    r"Exporter_[A-Za-z0-9_]+|GetScenarioTitle|SetScenarioTitle|GetBuildNumber)\b")

_FENCE = re.compile(r"```[a-zA-Z]*[ \t]*\r?\n(.*?)```", re.DOTALL)
_HEAD = re.compile(r"^(#{1,6})\s+(.*)$")
_NUM = re.compile(r"^(\d+(?:\.\d+)*)\.?\s+(.*)$")
_TICK = re.compile(r"`([^`]+)`")

# Parameter table type and returned object for the common calls, using the
# CommandLua documentation's own type names (the same names as the selector,
# wrapper and table sections of the reference). These point the LLM at the
# right section of the local reference; they add no function names.
PARAM_TYPES = {
    "ScenEdit_AddUnit": ["NewUnit"],
    "ScenEdit_GetUnit": ["UnitSelector"],
    "ScenEdit_SetUnit": ["UnitSelector"],
    "ScenEdit_DeleteUnit": ["UnitSelector"],
    "ScenEdit_KillUnit": ["UnitSelector"],
    "ScenEdit_UpdateUnit": ["UnitUpdate"],
    "ScenEdit_UpdateUnitCargo": ["UnitCargoUpdate"],
    "ScenEdit_SetUnitDamage": ["DamageOptions"],
    "ScenEdit_GetContact": ["ContactSelector"],
    "ScenEdit_AttackContact": ["AttackOptions"],
    "ScenEdit_GetDoctrine": ["DoctrineSelector"],
    "ScenEdit_SetDoctrine": ["DoctrineSelector"],
    "ScenEdit_GetDoctrineWRA": ["DoctrineWRASelector"],
    "ScenEdit_SetDoctrineWRA": ["DoctrineWRASelector"],
    "ScenEdit_AddMission": ["NewMission"],
    "ScenEdit_GetReferencePoint": ["ReferencePointSelector"],
    "ScenEdit_SetReferencePoint": ["ReferencePointSelector"],
    "ScenEdit_DeleteReferencePoint": ["ReferencePointSelector"],
    "ScenEdit_GetSideOptions": ["SideOption"],
    "ScenEdit_SetSideOptions": ["SideOption"],
    "ScenEdit_SetEvent": ["EventUpdate"],
    "ScenEdit_SetEventTrigger": ["EventTriggerUpdate"],
    "ScenEdit_SetEventCondition": ["EventConditionUpdate"],
    "ScenEdit_SetEventAction": ["EventActionUpdate"],
    "ScenEdit_SetSpecialAction": ["EventSpecialAction"],
    "ScenEdit_AddWeaponToUnitMagazine": ["Weapon2Magazine"],
}
RETURNS = {
    "ScenEdit_AddUnit": "Unit wrapper (nil on failure; read _errmsg_)",
    "ScenEdit_GetUnit": "Unit wrapper or nil",
    "VP_GetUnit": "Unit wrapper or nil",
    "ScenEdit_GetContact": "Contact wrapper or nil",
    "VP_GetContact": "Contact wrapper or nil",
    "ScenEdit_GetContacts": "table of Contact wrappers",
    "ScenEdit_AddMission": "Mission wrapper or nil",
    "ScenEdit_GetMission": "Mission wrapper or nil",
    "VP_GetSide": "Side wrapper or nil",
    "VP_GetSides": "table of Side wrapper objects (not side-name strings)",
    "VP_GetScenario": "Scenario wrapper",
    "ScenEdit_AddReferencePoint": "ReferencePoint wrapper or nil",
    "ScenEdit_GetReferencePoint": "ReferencePoint wrapper or nil",
    "ScenEdit_GetReferencePoints": "table of ReferencePoint wrappers",
    "ScenEdit_GetDoctrine": "Doctrine table, same field names as the setter",
    "ScenEdit_GetEvent": "Event wrapper or nil",
    "ScenEdit_GetLoadout": "Loadout wrapper or nil",
    "ScenEdit_MsgBox": ("the button name 'Yes', 'No' or 'Cancel' on build 1900.20 (older docs: "
                        "6, 7, 2; accept both); modal, pauses the sim"),
}
# getter -> wrapper, for reading property writes out of validated scripts
GETTER_WRAPPER = {
    "ScenEdit_GetUnit": "Unit", "VP_GetUnit": "Unit", "ScenEdit_AddUnit": "Unit",
    "ScenEdit_GetContact": "Contact", "VP_GetContact": "Contact",
    "ScenEdit_GetMission": "Mission", "ScenEdit_AddMission": "Mission",
    "VP_GetSide": "Side", "VP_GetScenario": "Scenario",
    "ScenEdit_GetReferencePoint": "ReferencePoint",
    "ScenEdit_AddReferencePoint": "ReferencePoint",
    "ScenEdit_GetEvent": "Event", "ScenEdit_GetLoadout": "Loadout",
    "ScenEdit_GetZone": "Zone",
}
# stated in the bridge contract and the pack's system prompt
KNOWN_ABSENT = {"ScenEdit_GetSides", "ScenEdit_GetUnits"}


def norm(text):
    return re.sub(r"[^0-9a-z]+", "", str(text or "").lower())


def _sections(md_text):
    """Split markdown into sections with heading level, number, title and the
    h2 title they sit under. Body keeps its code fences."""
    out, cur, h2 = [], None, ""
    for line in md_text.splitlines():
        m = _HEAD.match(line)
        if m and not line.startswith("#!"):
            level, title = len(m.group(1)), m.group(2).strip()
            num, bare = "", title
            nm = _NUM.match(title)
            if nm:
                num, bare = nm.group(1), nm.group(2).strip()
            if level <= 2:
                h2 = bare if level == 2 else h2
            cur = {"level": level, "num": num, "title": bare, "h2": h2, "lines": []}
            out.append(cur)
            continue
        if cur is None:
            cur = {"level": 0, "num": "", "title": "Preamble", "h2": "", "lines": []}
            out.append(cur)
        cur["lines"].append(line)
    for s in out:
        s["body"] = "\n".join(s.pop("lines")).strip()
    return out


def _names_from_title(title):
    """'Doctrine / ROE / WCS family' -> ['Doctrine', 'ROE', 'WCS family'];
    'Sensor, Weapon, Magazine, Loadout wrappers' -> the four wrapper names."""
    t = re.sub(r"\b(wrappers?|tables?)\b", "", title, flags=re.IGNORECASE)
    parts = re.split(r"\s*/\s*|\s*,\s*|\s+and\s+", t)
    return [p.strip() for p in parts if p.strip()]


def balanced_call(code, start):
    """Return the text from start through the parenthesis that closes the
    first '(' after start, skipping strings and comments. None if unbalanced."""
    i = code.find("(", start)
    if i < 0 or i - start > 80:
        return None
    depth, j, n = 0, i, len(code)
    while j < n:
        ch = code[j]
        if ch in "\"'":
            q = ch
            j += 1
            while j < n and code[j] != q:
                j += 2 if code[j] == "\\" else 1
        elif code.startswith("--", j):
            k = code.find("\n", j)
            j = n if k < 0 else k
            continue
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return code[start:j + 1]
        j += 1
    return None


def extract_calls(code):
    """[(symbol, call_text)] for every CMO API call in a script, including the
    pcall(Sym, ...) form."""
    out = []
    for m in API_PATTERN.finditer(code or ""):
        sym = m.group(0)
        # pcall(Sym, a, b) -> keep the whole pcall
        pre = code[max(0, m.start() - 12):m.start()]
        if re.search(r"pcall\s*\(\s*$", pre):
            st = code.rfind("pcall", 0, m.start())
            call = balanced_call(code, st)
        else:
            after = code[m.end():m.end() + 2]
            if not after.lstrip().startswith("("):
                continue
            call = balanced_call(code, m.start())
        if call:
            out.append((sym, re.sub(r"[ \t]+", " ", call.strip())))
    return out


def property_writes(code):
    """{(wrapper, prop)} assigned on variables bound from a known getter."""
    binds = {}
    for m in re.finditer(r"\blocal\s+([A-Za-z_]\w*)\s*=\s*(" + "|".join(GETTER_WRAPPER) + r")\s*\(",
                         code or ""):
        binds[m.group(1)] = GETTER_WRAPPER[m.group(2)]
    writes = set()
    for var, wrapper in binds.items():
        for m in re.finditer(r"\b" + re.escape(var) + r"\.([A-Za-z_]\w*)\s*=(?!=)", code):
            writes.add((wrapper, m.group(1)))
    return writes


class ApiReference:
    def __init__(self, kp_dir, lib_dir, index_path, validated_path, autobuild=True):
        self.kp = Path(kp_dir)
        self.lib = Path(lib_dir)
        self.index_path = Path(index_path)
        self.validated_path = Path(validated_path)
        self.idx = None
        if self.index_path.exists():
            try:
                self.idx = json.loads(self.index_path.read_text(encoding="utf-8"))
            except Exception:
                self.idx = None
        if self.idx is None and autobuild:
            self.idx = self.build()
        self._validated = None

    # -- build -------------------------------------------------------------
    def build(self):
        md_path = self.kp / "cmo_bridge_master_reference_v4.md"
        if not md_path.exists():
            md_path = self.lib / "cmo_comprehensive_unified_library_v3.md"
        md = md_path.read_text(encoding="utf-8", errors="replace") if md_path.exists() else ""
        secs = _sections(md)

        known = set()
        try:
            known = set(json.loads((self.kp / "cmo_known_api_index.json")
                                   .read_text(encoding="utf-8")).get("symbols", []))
        except Exception:
            pass
        env = set()
        try:
            env = set(json.loads((self.kp / "cmo_environment_symbols.json")
                                 .read_text(encoding="utf-8")).get("symbols", []))
        except Exception:
            pass

        symbols = {}

        def sym(name):
            return symbols.setdefault(name, {
                "name": name, "category": "", "pro_only": False, "signatures": [],
                "notes": [], "examples": [], "params": PARAM_TYPES.get(name, []),
                "returns": RETURNS.get(name, ""),
            })

        enums, selectors, wrappers, tables = {}, {}, {}, {}
        group_map = {"Data type library": enums, "Selector library": selectors,
                     "Wrapper library": wrappers, "Table library": tables}
        for s in secs:
            if s["level"] == 3 and s["h2"] in group_map and s["num"]:
                entry = {"title": s["title"], "num": s["num"], "body": s["body"]}
                for n in _names_from_title(s["title"]):
                    group_map[s["h2"]][norm(n)] = dict(entry, name=n)
                group_map[s["h2"]][norm(s["title"])] = dict(entry, name=s["title"])
            elif s["level"] == 2 and s["h2"] in group_map:
                group_map[s["h2"]]["_index"] = {"title": s["title"], "num": s["num"],
                                                "body": s["body"], "name": s["title"]}
            elif s["level"] == 3 and s["h2"] == "Full function catalog":
                cat = s["title"]
                for t in _TICK.findall(s["body"]):
                    m = API_PATTERN.match(t)
                    if m:
                        r = sym(m.group(0))
                        r["category"] = r["category"] or cat
                        if "professional" in cat.lower():
                            r["pro_only"] = True
            elif s["level"] == 3 and s["h2"] == "Detailed function notes and examples":
                for t in _TICK.findall(s["title"]):
                    m = API_PATTERN.match(t)
                    if not m:
                        continue
                    r = sym(m.group(0))
                    # 'Name()' in a heading lists the call, it does not say it
                    # takes no arguments; only a filled parameter list counts
                    if re.search(r"\(\s*[^)\s][^)]*\)", t) and t not in r["signatures"]:
                        r["signatures"].append(t)
                    note = {"ref": s["num"], "title": s["title"], "body": s["body"]}
                    if note not in r["notes"]:
                        r["notes"].append(note)

        # every code block in the reference, plus the recipe manifest, is an
        # example for each symbol it calls
        examples, seen = [], set()

        def add_example(source, title, code):
            code = code.strip()
            h = hashlib.sha1(code.encode("utf-8")).hexdigest()[:10]
            if not code or h in seen:
                return
            seen.add(h)
            used = sorted(set(API_PATTERN.findall(code)))
            if not used:
                return
            examples.append({"id": h, "source": source, "title": title, "code": code,
                             "symbols": used})

        for s in secs:
            for block in _FENCE.findall(s["body"]):
                where = "{} {}".format(s["num"], s["title"]).strip()
                add_example("reference", where, block)
        man = self.lib / "snippets" / "recipe_manifest.json"
        if man.exists():
            try:
                for b in json.loads(man.read_text(encoding="utf-8")):
                    add_example("recipe", b.get("heading", "recipe"), b.get("code", ""))
            except Exception:
                pass
        simctl = self.lib / "snippets" / "_sim_control_authoritative.lua"
        if simctl.exists():
            add_example("recipe", "Authoritative simulation control",
                        simctl.read_text(encoding="utf-8", errors="replace"))

        # section 12 examples first for their own symbol, then the rest
        for i, ex in enumerate(examples):
            for u in ex["symbols"]:
                sym(u)["examples"].append(i)
        for r in symbols.values():
            def rank(i, r=r):
                ex = examples[i]
                own = any(ex["title"].startswith(n["ref"] + " ") for n in r["notes"])
                return (0 if own else 1 if ex["source"] == "reference" else 2,
                        len(ex["symbols"]), len(ex["code"]))
            r["examples"] = sorted(set(r["examples"]), key=rank)

        absent = set(KNOWN_ABSENT)
        rag = self.kp / "CMO_LUA_SESSION_RAG.md"
        if rag.exists():
            txt = rag.read_text(encoding="utf-8", errors="replace")
            for m in re.finditer(r"(?i)confirmed absent[^\n]*\n?((?:[^\n]+\n?){0,6})", txt):
                para = m.group(0).split("\n\n")[0]
                absent |= set(API_PATTERN.findall(para))
        for name in absent:
            if name in symbols and (name in known or name in env):
                continue
            sym(name)

        idx = {
            "meta": {"built": time.strftime("%Y-%m-%dT%H:%M:%S"),
                     "source": md_path.name, "symbols": len(symbols),
                     "examples": len(examples)},
            "known": sorted(known), "env": sorted(env), "absent": sorted(absent),
            "symbols": symbols, "examples": examples,
            "enums": enums, "selectors": selectors, "wrappers": wrappers, "tables": tables,
        }
        self.index_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.index_path.with_name(self.index_path.name + ".tmp")
        tmp.write_text(json.dumps(idx), encoding="utf-8")
        os.replace(str(tmp), str(self.index_path))
        self.idx = idx
        return idx

    # -- validated calls -----------------------------------------------------
    def _load_validated(self):
        if self._validated is not None:
            return self._validated
        calls, writes = {}, {}
        if self.validated_path.exists():
            for line in self.validated_path.read_text(encoding="utf-8").splitlines():
                try:
                    r = json.loads(line)
                except Exception:
                    continue
                if r.get("kind") == "write":
                    writes.setdefault(r["wrapper"], {})[r["prop"]] = r
                else:
                    calls.setdefault(r.get("symbol", ""), []).append(r)
        self._validated = (calls, writes)
        return self._validated

    def record_validated(self, code, session="", cycle=None, max_per_symbol=12):
        """Keep the call shapes from a script that ran with no error. Returns
        the number of new call shapes stored."""
        calls, writes = self._load_validated()
        new = []
        for s, call in extract_calls(code):
            if len(call) > 900:
                call = call[:880] + " ...)"
            h = hashlib.sha1(norm(call).encode("utf-8")).hexdigest()[:10]
            have = calls.setdefault(s, [])
            if any(r.get("h") == h for r in have):
                continue
            rec = {"kind": "call", "symbol": s, "call": call, "h": h,
                   "session": str(session or ""), "cycle": cycle,
                   "ts": time.strftime("%Y-%m-%dT%H:%M:%S")}
            have.append(rec)
            new.append(rec)
        for wrapper, prop in property_writes(code):
            if prop in writes.setdefault(wrapper, {}):
                continue
            rec = {"kind": "write", "wrapper": wrapper, "prop": prop,
                   "session": str(session or ""), "cycle": cycle,
                   "ts": time.strftime("%Y-%m-%dT%H:%M:%S")}
            writes[wrapper][prop] = rec
            new.append(rec)
        if new:
            self.validated_path.parent.mkdir(parents=True, exist_ok=True)
            with self.validated_path.open("a", encoding="utf-8") as f:
                for r in new:
                    f.write(json.dumps(r, ensure_ascii=False) + "\n")
            # keep the file bounded: trim each symbol to its newest shapes
            if any(len(v) > max_per_symbol * 2 for v in calls.values()):
                self._compact(max_per_symbol)
        return sum(1 for r in new if r["kind"] == "call")

    def _compact(self, keep):
        calls, writes = self._load_validated()
        for s in calls:
            calls[s] = calls[s][-keep:]
        tmp = self.validated_path.with_name(self.validated_path.name + ".tmp")
        with tmp.open("w", encoding="utf-8") as f:
            for s in sorted(calls):
                for r in calls[s]:
                    f.write(json.dumps(r, ensure_ascii=False) + "\n")
            for w in sorted(writes):
                for p in sorted(writes[w]):
                    f.write(json.dumps(writes[w][p], ensure_ascii=False) + "\n")
        os.replace(str(tmp), str(self.validated_path))

    def validated_calls(self, symbol):
        return list(reversed(self._load_validated()[0].get(symbol, [])))

    def validated_writes(self, wrapper):
        return sorted(self._load_validated()[1].get(wrapper, {}).keys())

    # -- reads -----------------------------------------------------------------
    @property
    def ok(self):
        return bool(self.idx)

    def all_symbols(self):
        """Every symbol that may be called: documented, indexed or confirmed
        present. Confirmed-absent names are excluded."""
        if not self.idx:
            return []
        known = set(self.idx["known"]) | set(self.idx["env"])
        absent = set(self.idx["absent"]) - known
        return sorted((set(self.idx["symbols"]) | known) - absent)

    def status(self, name):
        """(known_in_index, confirmed_in_build, confirmed_absent, pro_only)."""
        if not self.idx:
            return False, False, False, False
        r = self.idx["symbols"].get(name, {})
        known = name in self.idx["known"] or name in self.idx["env"]
        return (known, name in self.idx["env"],
                name in self.idx["absent"] and not known, bool(r.get("pro_only")))

    def resolve(self, name):
        """Exact symbol for a possibly mis-cased name, else None."""
        if not self.idx:
            return None
        if name in self.idx["known"] or name in self.idx["env"]:
            return name
        if name in self.idx["symbols"] and name not in self.idx["absent"]:
            return name
        low = name.lower()
        for s in self.all_symbols():
            if s.lower() == low:
                return s
        return None

    def nearest(self, name, n=6):
        # drop stubs such as 'ScenEdit_Get' that an index can carry
        pool = [s for s in self.all_symbols() if len(s.split("_", 1)[-1]) > 3]
        hits = difflib.get_close_matches(name, pool, n=n, cutoff=0.6)
        if len(hits) < n and "_" in name:
            fam = name.split("_", 1)[0] + "_"
            stem = re.sub(r"^(Get|Set|Add|Delete|Remove|Update)", "",
                          name.split("_", 1)[1]) if "_" in name else ""
            for s in pool:
                if s.startswith(fam) and stem and stem.lower()[:5] in s.lower() and s not in hits:
                    hits.append(s)
                if len(hits) >= n:
                    break
        return hits[:n]

    def family(self, name, n=12):
        """Symbols in the same catalog category, else the same prefix."""
        if not self.idx:
            return []
        r = self.idx["symbols"].get(name)
        cat = r.get("category") if r else ""
        if cat:
            out = [s for s, v in self.idx["symbols"].items()
                   if v.get("category") == cat and s != name]
        else:
            pre = name.split("_", 1)[0] + "_"
            out = [s for s in self.all_symbols() if s.startswith(pre) and s != name]
        return sorted(out)[:n]

    def symbols_matching(self, needle):
        """List symbols by prefix, substring or catalog category."""
        if not self.idx:
            return []
        n = (needle or "").strip().lower()
        out = []
        for s in self.all_symbols():
            r = self.idx["symbols"].get(s, {})
            if not n or s.lower().startswith(n) or n in s.lower() or \
                    n in (r.get("category") or "").lower():
                out.append(s)
        return out

    def _lookup(self, group, name):
        if not self.idx:
            return None
        g = self.idx.get(group, {})
        key = norm(name)
        if key in g:
            return g[key]
        for k, v in g.items():
            if k != "_index" and (key and (key in k or k in key)):
                return v
        return None

    def wrapper(self, name):
        return self._lookup("wrappers", name)

    def selector(self, name):
        return self._lookup("selectors", name)

    def enum(self, name):
        hit = self._lookup("enums", name)
        if hit is None:
            hit = self._lookup("tables", name)
        return hit

    def group_names(self, group):
        if not self.idx:
            return []
        return sorted({v["name"] for k, v in self.idx.get(group, {}).items() if k != "_index"})

    def examples_for(self, name):
        if not self.idx:
            return []
        r = self.idx["symbols"].get(name)
        if not r:
            return []
        return [self.idx["examples"][i] for i in r.get("examples", [])]

    def symbols_in(self, text):
        return sorted(set(API_PATTERN.findall(text or "")))

    # -- rendering ---------------------------------------------------------------
    def render(self, name, full=False, lessons=None, max_examples=None):
        """The exact reference block for one symbol. lessons is an optional
        list of preformatted lesson lines about this symbol."""
        if not self.idx:
            return "### API {}\nAPI index unavailable.".format(name)
        exact = self.resolve(name)
        known, in_env, absent, pro = self.status(exact or name)
        if exact is None:
            lines = ["### API {}  [NOT IN THE LOCAL INDEX]".format(name)]
            if absent:
                lines.append("CONFIRMED ABSENT on this build. Do not call it.")
            else:
                lines.append("No CMO symbol by this name is known locally. Do not call it.")
            near = self.nearest(name)
            if near:
                lines.append("NEAREST KNOWN: " + ", ".join(near))
            return "\n".join(lines)
        r = self.idx["symbols"].get(exact, {"category": "", "signatures": [], "notes": [],
                                            "params": PARAM_TYPES.get(exact, []),
                                            "returns": RETURNS.get(exact, "")})
        flags = ["category: {}".format(r.get("category") or "uncatalogued"),
                 "in local index: {}".format("yes" if known else "no"),
                 "present in this build: {}".format("yes" if in_env else "not confirmed")]
        if pro:
            flags.append("PROFESSIONAL EDITION ONLY (guard it; absent on the recreational console)")
        lines = ["### API {}  [{}]".format(exact, " | ".join(flags))]
        sigs = r.get("signatures") or []
        lines.append("SIGNATURE: " + ("; ".join(sigs) if sigs
                                      else "{}(...) - no documented signature in the local "
                                           "reference; use the examples".format(exact)))
        if r.get("params"):
            parts = []
            for p in r["params"]:
                sel = self.selector(p)
                parts.append("{} (reference {}: {})".format(p, sel["num"], self._field_list(sel["body"]))
                             if sel else p)
            lines.append("PARAMETER TABLE TYPE: " + "; ".join(parts) +
                         ". Further accepted fields, where documented, are in the notes; "
                         "BRIDGE_QUERY: PARAMS {} lists them together.".format(exact))
        if r.get("returns"):
            lines.append("RETURNS: " + r["returns"])
        for n in r.get("notes", []):
            body = n["body"] if full else self._clip(n["body"], 2600)
            lines.append("NOTES (reference {} {}):\n{}".format(n["ref"], n["title"], body))
        val = self.validated_calls(exact)
        if val:
            lines.append("VALIDATED ON THIS BUILD (ran with no console error, newest first):")
            for v in val[:(12 if full else 3)]:
                where = " [session {} cycle {}]".format(v.get("session", "?"), v.get("cycle", "?"))
                lines.append("  " + v["call"] + where)
        if lessons:
            lines.append("LESSONS ABOUT {}:".format(exact))
            lines.extend("  " + l for l in lessons)
        exs = self.examples_for(exact)
        own_refs = {n["ref"] for n in r.get("notes", [])}
        shown = 0
        limit = max_examples if max_examples is not None else (len(exs) if full else 2)
        extra = []
        for ex in exs:
            if any(ex["title"].startswith(ref + " ") for ref in own_refs) and not full:
                continue           # already inside the notes above
            if shown >= limit:
                extra.append(ex)
                continue
            lines.append("EXAMPLE [{}: {}]\n```lua\n{}\n```".format(
                ex["source"], ex["title"], ex["code"] if full else self._clip(ex["code"], 1400)))
            shown += 1
        if extra:
            lines.append("MORE EXAMPLES: {} more ({}). Ask BRIDGE_QUERY: EXAMPLES {}".format(
                len(extra), "; ".join(e["title"] for e in extra[:5]), exact))
        if not r.get("notes") and not sigs:
            fam = self.family(exact, 8)
            if fam:
                lines.append("SAME FAMILY: " + ", ".join(fam))
        return "\n".join(lines)

    def render_signature(self, name):
        exact = self.resolve(name)
        if not exact:
            return self.render(name)
        r = self.idx["symbols"].get(exact, {})
        sigs = r.get("signatures") or ["{}(...)".format(exact)]
        _k, in_env, _a, pro = self.status(exact)
        extra = "  [Pro only]" if pro else ""
        if not in_env:
            extra += "  [not confirmed in this build]"
        if r.get("params"):
            extra += "  params: " + ", ".join(r["params"])
        if r.get("returns"):
            extra += "  returns: " + r["returns"]
        return "{}{}".format("; ".join(sigs), extra)

    def render_examples(self, name, limit=None):
        exact = self.resolve(name)
        if not exact:
            return self.render(name)
        exs = self.examples_for(exact)
        val = self.validated_calls(exact)
        shown = exs if limit is None else exs[:limit]
        lines = ["### EXAMPLES {} ({}validated first)".format(
            exact, "all, " if limit is None or len(exs) <= limit else
            "{} of {}, ".format(len(shown), len(exs)))]
        for v in val[:(None if limit is None else 6)]:
            lines.append("VALIDATED [session {} cycle {}]: {}".format(
                v.get("session", "?"), v.get("cycle", "?"), v["call"]))
        for ex in shown:
            lines.append("EXAMPLE [{}: {}]\n```lua\n{}\n```".format(ex["source"], ex["title"], ex["code"]))
        if len(shown) < len(exs):
            lines.append("{} more: BRIDGE_QUERY: EXAMPLES {}".format(len(exs) - len(shown), exact))
        if len(lines) == 1:
            lines.append("No example in the local library calls {}.".format(exact))
        return "\n".join(lines)

    def render_wrapper(self, name, lessons=None):
        w = self.wrapper(name)
        if not w:
            return "### PROPS {}\nNo wrapper by that name. Wrappers: {}".format(
                name, ", ".join(self.group_names("wrappers")))
        lines = ["### PROPS {} wrapper (reference {} {})".format(w["name"], w["num"], w["title"]),
                 w["body"]]
        setters = [s for s, ret in GETTER_WRAPPER.items() if ret.lower() == w["name"].lower()]
        if setters:
            lines.append("OBTAINED FROM: " + ", ".join(sorted(setters)))
        writes = self.validated_writes(w["name"])
        if writes:
            lines.append("ASSIGNED WITHOUT A CONSOLE ERROR IN A VALIDATED RUN: " + ", ".join(writes))
        lines.append("WRITABILITY: only the setter fields in the matching ScenEdit_Set* call "
                     "are documented as settable. Direct assignment to a wrapper field is "
                     "confirmed only where listed above or in a VERIFIED lesson. The live "
                     "field list is printable at runtime as obj.fields; read every write back.")
        if lessons:
            lines.append("LESSONS:")
            lines.extend("  " + l for l in lessons)
        return "\n".join(lines)

    def render_selector(self, name):
        sel = self.selector(name)
        if sel:
            users = sorted(s for s, ps in PARAM_TYPES.items() if sel["name"] in ps)
            out = "### PARAMS {} (reference {} {})\n{}".format(sel["name"], sel["num"],
                                                               sel["title"], sel["body"])
            if users:
                out += "\nUSED BY: " + ", ".join(users)
            return out
        exact = self.resolve(name)
        if exact:
            r = self.idx["symbols"].get(exact, {})
            parts = ["### PARAMS {}".format(exact), "SIGNATURE: " + self.render_signature(exact)]
            for p in r.get("params", []):
                s2 = self.selector(p)
                if s2:
                    parts.append("{} (reference {}):\n{}".format(p, s2["num"], s2["body"]))
            for n in r.get("notes", []):
                fields = re.findall(r"(?im)^(?:representative|minimum|official|current)[^\n]*fields[^\n]*:\s*\n((?:\s*-\s*`?[^\n]+\n?)+)",
                                    n["body"])
                for f in fields:
                    parts.append("FIELDS (reference {}):\n{}".format(n["ref"], f.strip()))
            if len(parts) == 2:
                parts.append("No parameter table is documented for {}; see BRIDGE_QUERY: API {}".format(
                    exact, exact))
            return "\n".join(parts)
        return "### PARAMS {}\nNo selector or symbol by that name. Selectors: {}".format(
            name, ", ".join(self.group_names("selectors")))

    def render_enum(self, name):
        e = self.enum(name)
        if not e:
            return "### ENUM {}\nNo data type by that name. Types: {}".format(
                name, ", ".join(self.group_names("enums")))
        return "### ENUM {} (reference {} {})\n{}".format(e["name"], e["num"], e["title"], e["body"])

    @staticmethod
    def _field_list(body):
        f = re.findall(r"`([A-Za-z_][A-Za-z0-9_]*)`", body or "")
        seen, out = set(), []
        for x in f:
            if x not in seen:
                seen.add(x)
                out.append(x)
        return ", ".join(out[:40]) if out else "see reference"

    @staticmethod
    def _clip(text, n):
        if len(text) <= n:
            return text
        t = text[:n]
        if t.count("```") % 2:
            t += "\n```"
        return t + "\n[... clipped; add 'full' to the query for the rest]"
