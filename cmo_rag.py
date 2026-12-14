"""
cmo_rag.py  -  CMO CommandLua retrieval for the LLM bridge
=========================================================
Zero-dependency, stdlib-only retrieval over the local CMO knowledge pack. No
embeddings, no network, no third-party packages: safe on a locked office
machine. Five parts:

  1. DOC RETRIEVAL      lexical TF-IDF (cosine) over the v4 master reference,
                        the recipe snippets, the authoritative sim-control
                        snippet, curated and harvested lessons and operator
                        feedback. Identical chunks are indexed once. Queries
                        that name an exact API symbol rank the sections about
                        that symbol above loosely related text.
  2. API REFERENCE      cmo_rag_api.ApiReference: exact, per-symbol reference
                        (signature, parameter table, returns, notes, examples,
                        validated calls, confirmed present / Pro only /
                        confirmed absent), plus wrapper, selector and enum
                        sections by name.
  3. PLATFORM DATABASE  cmo_rag_db.PlatformDB: DB3000 v515 catalog with
                        exact / partial / fuzzy names, operator country,
                        service, introduction year, in-service year, DBID
                        reverse lookup and complete loadout inventories.
  4. LESSONS            cmo_rag_lessons.LessonStore: verified / hypothesis /
                        disproven, with runtime-evidence rules.
  5. QUERIES + PLANNER  cmo_rag_query: BRIDGE_QUERY lines answered on demand,
                        and a planner that broadens or refines retrieval when
                        cycles keep failing instead of resending the same
                        context.

Build:        python cmo_rag.py --build
Ask:          python cmo_rag.py --ask "API ScenEdit_SetUnit"
              python cmo_rag.py --ask "DB F-16 country=Israel active=2016"
              python cmo_rag.py --ask "LOADOUTS 5456"
Retrieve:     python cmo_rag.py --query "spawn a CAP box and patrol mission"
Lessons:      python cmo_rag.py --lessons [--status hypothesis]
              python cmo_rag.py --verify L-1a2b3c4d
              python cmo_rag.py --disprove L-1a2b3c4d --reason "readback showed 0"
Feedback:     python cmo_rag.py --feedback "prefer GUIDs for missions" --tag missions

The bridge imports CmoRag; each cycle it calls .retrieve(...) and, when the
LLM asks, .answer_queries(...).
"""

import argparse
import csv
import json
import math
import os
import re
from collections import Counter, defaultdict
from pathlib import Path

from cmo_rag_api import API_PATTERN, ApiReference
from cmo_rag_db import NEUTRAL_SIDE_WORDS, GENERIC_OPERATORS, PlatformDB, match_country, toks
from cmo_rag_db import catalog_has, default_archive, open_catalog
from cmo_rag_lessons import LessonStore, harvest_findings, lesson_id
from cmo_rag_query import QUERY_HELP, RetrievalPlanner, parse_queries

HERE = Path(__file__).resolve().parent
LIB = HERE / "lua_unified"
IDX = HERE / "rag_index"

MD_PATH = LIB / "cmo_comprehensive_unified_library_v3.md"
MANIFEST = LIB / "snippets" / "recipe_manifest.json"
SIMCTL = LIB / "snippets" / "_sim_control_authoritative.lua"
CSV_PATH = LIB / "cmo_lookup_library_clean_v2.csv"

# Knowledge pack v4: preferred when present. Its master reference contains the
# whole v3 library, so v3 is indexed only when v4 is missing.
KP = HERE / "knowledge_pack"
KP_MD = KP / "cmo_bridge_master_reference_v4.md"
KP_CSV = KP / "cmo_lookup_library_clean.csv"
KP_SYSPROMPT = KP / "CMO_BRIDGE_SYSTEM_PROMPT.txt"
KP_PROTOCOL = KP / "CMO_BRIDGE_TERMINAL_PROTOCOL.md"
KP_LESSONS = KP / "CMO_LUA_SESSION_RAG.md"
KP_PINNED = KP / "CMO_PINNED_RULES.txt"
KP_PINNED_COMMANDER = KP / "CMO_PINNED_RULES_COMMANDER.txt"
DB515 = KP / "db515"
# guides and the worked example scenario
EXAMPLE_DIR = HERE / "examples" / "Election Day Surprise"
GUIDE_DOCS = [(HERE / "docs" / "SCENARIO_DESIGN_CHECKLIST.md", "design", "Design checklist"),
              (HERE / "docs" / "SETUP.md", "guide", "Setup guide"),
              (EXAMPLE_DIR / "README.md", "example", "Example: Election Day Surprise")]
EXAMPLE_PARTS = ["EDS_00_sides_time.lua", "EDS_01_refpoints_keys.lua", "EDS_02_units.lua",
                 "EDS_03_missions.lua", "EDS_04_events.lua", "EDS_05_verify.lua"]

# Every file the knowledge base is built from. The v3 bundle in lua_unified
# is contained in full in the v4 master reference and the recipe manifest;
# audit() proves that on every check rather than assuming it.
KNOWLEDGE_FILES = [
    ("v4 master reference", KP_MD),
    ("known API index", KP / "cmo_known_api_index.json"),
    ("symbols confirmed in this build", KP / "cmo_environment_symbols.json"),
    ("operating rules", KP_SYSPROMPT),
    ("terminal protocol", KP_PROTOCOL),
    ("curated session lessons", KP_LESSONS),
    ("pinned rules", KP_PINNED),
    ("pinned rules, commander", KP_PINNED_COMMANDER),
    ("inspection script", KP / "CMO_BRIDGE_INSPECT.lua"),
    ("lookup CSV (pack)", KP_CSV),
    ("lookup Lua module, all (pack)", KP / "cmo_lookup_library_all.lua"),
    ("lookup Lua module, platforms (pack)", KP / "cmo_lookup_library_platforms.lua"),
    ("v515 platform catalog", DB515 / "cmo_platform_lookup_corrected.csv"),
    ("v515 aircraft loadouts", DB515 / "cmo_aircraft_loadouts.csv"),
    ("v3 unified library", MD_PATH),
    ("v3 lookup CSV", CSV_PATH),
    ("v3 lookup Lua module, all", LIB / "cmo_lookup_library_all_v2.lua"),
    ("v3 lookup Lua module, platforms", LIB / "cmo_lookup_library_platforms_v2.lua"),
    ("v3 recipe manifest", MANIFEST),
    ("sim-control snippet", SIMCTL),
]
DB515_DOCS = [DB515 / "README_FINAL.md", DB515 / "cmo_stage4_summary.md",
              DB515 / "cmo_target_aircraft_loadout_report.md"]
KNOWLEDGE_FILES += [
    ("v515 weapons per loadout", DB515 / "cmo_aircraft_loadout_weapon_totals.csv"),
    ("v515 weapon components (raw)", DB515 / "cmo_aircraft_loadout_weapons.csv"),
    ("v515 aircraft catalog", DB515 / "cmo_aircraft_lookup.csv"),
    ("v515 nested loadout Lua module", DB515 / "cmo_aircraft_loadouts.lua"),
    ("v515 platform Lua module", DB515 / "cmo_platform_lookup_corrected.lua"),
    ("v515 extraction README", DB515 / "README_FINAL.md"),
    ("v515 extraction summary", DB515 / "cmo_stage4_summary.md"),
    ("v515 target aircraft report", DB515 / "cmo_target_aircraft_loadout_report.md"),
    ("v515 target variant audit", DB515 / "cmo_target_aircraft_variant_audit.csv"),
    ("v515 extraction scanner", DB515 / "cmo_db515_stage4_scanner.py"),
]
OPTIONAL_FILES = [
    ("v515 country names", DB515 / "cmo_enum_operatorcountry.csv"),
    ("v515 service names", DB515 / "cmo_enum_operatorservice.csv"),
]
EXAMPLE_FILES = [(t, p) for p, _tag, t in GUIDE_DOCS] + \
    [("Example part " + f[4:6], EXAMPLE_DIR / f) for f in EXAMPLE_PARTS] + \
    [("Example QA harness", EXAMPLE_DIR / "qa" / "harness.py"),
     ("Example DBID audit", EXAMPLE_DIR / "EDS_DBID_AUDIT.md")]
# sources whose change makes the doc index stale
_DOC_SOURCES = [KP_MD, MD_PATH, KP_SYSPROMPT, KP_PROTOCOL, KP_LESSONS, MANIFEST, SIMCTL] + \
    DB515_DOCS + [default_archive(DB515)] + [p for p, _t, _n in GUIDE_DOCS] + \
    [EXAMPLE_DIR / f for f in EXAMPLE_PARTS]
_API_SOURCES = [KP_MD, KP / "cmo_known_api_index.json", KP / "cmo_environment_symbols.json",
                KP_LESSONS, MANIFEST, SIMCTL]
_DB_SOURCES = [default_archive(DB515), DB515 / "cmo_db_version.txt",
               DB515 / "cmo_platform_lookup_corrected.csv", DB515 / "cmo_aircraft_loadouts.csv",
               DB515 / "cmo_aircraft_loadout_weapon_totals.csv"] + [p for _n, p in OPTIONAL_FILES]


def _stale(index_path, sources):
    """True when the index is missing or older than any source that exists."""
    if not index_path.exists():
        return True
    t = index_path.stat().st_mtime
    return any(p.exists() and p.stat().st_mtime > t + 1 for p in sources)


def _have(path):
    """A file exists here, or (catalog tables only) in the data archive."""
    if path.exists():
        return True
    return path.parent == DB515 and catalog_has(DB515, path.name)


def _where(path):
    if path.exists():
        return "{:>10,d} bytes".format(path.stat().st_size)
    return "in data/" + default_archive(DB515).name

# lesson section tags that matter to a commander giving orders; build,
# playtest pacing, database and event-plumbing lessons stay out of the
# orders prompt
COMMANDER_LESSON_TAGS = ("doctrine", "posture", "missions", "units and movement",
                         "special actions", "process")

_TOKEN = re.compile(r"[a-zA-Z_][a-zA-Z0-9_]+")
_SUBWORD = re.compile(r"[A-Z]+(?![a-z])|[A-Z][a-z]+|[a-z]+|[0-9]+")
STATUS_LABEL = {"verified": "VERIFIED", "hypothesis": "UNTESTED", "disproven": "KNOWN FALSE"}
STATUS_WEIGHT = {"verified": 1.25, "hypothesis": 0.85, "disproven": 0.0}


def normalize_key(text):
    if text is None:
        return None
    out = re.sub(r"[^0-9a-z]+", "_", str(text).lower())
    out = re.sub(r"_+", "_", out).strip("_")
    return out or None


def tokenize(text):
    """Whole CMO identifiers (ScenEdit_AddUnit) AND their subword pieces
    (scenedit, add, unit), so 'pause the sim' matches VP_PauseSimulation."""
    out = []
    for t in _TOKEN.findall(text or ""):
        out.append(t.lower())
        parts = _SUBWORD.findall(t)
        if len(parts) > 1:
            out.extend(p.lower() for p in parts if len(p) >= 2)
    return out


class Paths:
    """Every file the RAG reads or writes. Tests point index at a temp dir."""

    def __init__(self, index_dir=None):
        # CMO_RAG_INDEX_DIR lets a test run (or a second profile) keep its
        # lessons and validated calls apart from the shipped index
        env = os.environ.get("CMO_RAG_INDEX_DIR")
        self.idx = Path(index_dir) if index_dir else (Path(env) if env else IDX)
        self.idx.mkdir(parents=True, exist_ok=True)
        self.doc_index = self.idx / "doc_index.json"
        self.lookup_index = self.idx / "lookup_index.json"
        self.feedback = self.idx / "feedback.jsonl"
        self.lessons = self.idx / "lessons.jsonl"
        self.api_index = self.idx / "api_index.json"
        self.validated = self.idx / "validated_calls.jsonl"
        self.db515_index = self.idx / "db515_index.json"
        self.db515_loadouts = self.idx / "db515_loadouts.json"
        self.db515_weapons = self.idx / "db515_weapons.json"


DEFAULT_PATHS = None


def _default_paths():
    global DEFAULT_PATHS
    if DEFAULT_PATHS is None:
        DEFAULT_PATHS = Paths()
    return DEFAULT_PATHS


# --------------------------------------------------------------------------
# Corpus construction
# --------------------------------------------------------------------------
def _chunk_markdown(md_text):
    """Split a markdown file into heading-scoped chunks."""
    chunks, cur_head, buf = [], "Preamble", []
    for line in md_text.splitlines():
        if line.startswith("#"):
            if buf and any(x.strip() for x in buf):
                chunks.append((cur_head, "\n".join(buf).strip()))
            cur_head = line.lstrip("#").strip()
            buf = []
        else:
            buf.append(line)
    if buf and any(x.strip() for x in buf):
        chunks.append((cur_head, "\n".join(buf).strip()))
    return [(h, b) for h, b in chunks if len(b) >= 40]


def curated_lessons():
    """The hand-written session knowledge file, one doc per lesson paragraph,
    each with a stable C- id derived from its text."""
    out = []
    if not KP_LESSONS.exists():
        return out
    for head, body in _chunk_markdown(KP_LESSONS.read_text(encoding="utf-8", errors="replace")):
        raw = [p.strip() for p in re.split(r"\n\s*\n", body) if p.strip()]
        paras = []
        for p in raw:
            # a code block belongs to the lesson before it
            if p.startswith("```") and paras:
                paras[-1] = paras[-1] + "\n\n" + p
            else:
                paras.append(p)
        paras = [p for p in paras
                 if not p.startswith(("---", "```", "Each entry", "Paste the")) and len(p) >= 60]
        for p in paras:
            first = p.split("\n")[0]
            title = re.sub(r"[`*_]+", "", first).strip()[:70] or "lesson"
            # a curated paragraph led by UNTESTED is a claim, not a finding
            untested = re.match(r"^\W*UNTESTED\b", p) is not None
            out.append({"id": lesson_id(p, "C"), "kind": "lesson",
                        "tag": head.strip("# ").lower(),
                        "title": head.strip("# ") + " / " + title, "text": p,
                        "src": "curated_untested" if untested else "curated"})
    return out


def build_corpus(paths=None, store=None):
    paths = paths or _default_paths()
    docs, seen = [], set()

    def add(d):
        h = normalize_key(d["text"])
        h = (h or "")[:400] + str(len(d["text"]))
        if h in seen:
            return
        seen.add(h)
        docs.append(d)

    if KP_MD.exists():
        for i, (head, body) in enumerate(_chunk_markdown(KP_MD.read_text(
                encoding="utf-8", errors="replace"))):
            add({"id": "v4:{}".format(i), "kind": "doc", "tag": "reference_v4",
                 "title": head, "text": head + "\n" + body})
    elif MD_PATH.exists():
        for i, (head, body) in enumerate(_chunk_markdown(MD_PATH.read_text(
                encoding="utf-8", errors="replace"))):
            add({"id": "doc:{}".format(i), "kind": "doc", "tag": "reference",
                 "title": head, "text": head + "\n" + body})
    for extra, tag in ((KP_SYSPROMPT, "operating_rules"), (KP_PROTOCOL, "protocol")):
        if extra.exists():
            add({"id": "kp:{}".format(extra.stem), "kind": "doc", "tag": tag,
                 "title": extra.stem.replace("_", " "),
                 "text": extra.read_text(encoding="utf-8", errors="replace")})

    # the v515 extraction's own documentation: table chain, quantity
    # semantics and the audited target airframes
    for path in DB515_DOCS:
        with open_catalog(DB515, path.name) as f:
            text = f.read() if f is not None else None
        if text:
            for i, (head, body) in enumerate(_chunk_markdown(text)):
                add({"id": "db515:{}:{}".format(path.stem, i), "kind": "doc", "tag": "db515",
                     "title": "{} / {}".format(path.stem, head), "text": head + "\n" + body})

    # the design checklist, the new player guide and the worked example: the
    # README chunks plus the header comment of each build part
    for path, tag, label in GUIDE_DOCS:
        if path.exists():
            for i, (head, body) in enumerate(_chunk_markdown(path.read_text(
                    encoding="utf-8", errors="replace"))):
                add({"id": "{}:{}:{}".format(tag, path.stem, i), "kind": "doc", "tag": tag,
                     "title": "{} / {}".format(label, head), "text": head + "\n" + body})
    for f in EXAMPLE_PARTS:
        path = EXAMPLE_DIR / f
        if not path.exists():
            continue
        head = []
        for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
            if line.startswith("--"):
                head.append(line)
            elif head:
                break
        if head:
            add({"id": "example:{}".format(path.stem), "kind": "doc", "tag": "example",
                 "title": "Example: Election Day Surprise / {} (header)".format(f),
                 "text": "File examples/Election Day Surprise/{}\n{}".format(f, "\n".join(head))})

    if MANIFEST.exists():
        for i, b in enumerate(json.loads(MANIFEST.read_text(encoding="utf-8"))):
            add({"id": "recipe:{}".format(i), "kind": "recipe", "tag": b.get("topic", "misc"),
                 "title": b.get("heading", "recipe"),
                 "text": "{}\n{}".format(b.get("heading", ""), b.get("code", ""))})
    if SIMCTL.exists():
        add({"id": "simctl:0", "kind": "recipe", "tag": "sim_control",
             "title": "Authoritative simulation control (play/pause/time-compression/lifecycle)",
             "text": SIMCTL.read_text(encoding="utf-8", errors="replace")})

    for d in curated_lessons():
        add(d)

    if store is None:
        store = LessonStore(paths.lessons)
    for r in store.all(include_overrides=False):
        first = re.sub(r"\s+", " ", r.get("text", "")).strip()
        add({"id": r["id"], "kind": "lesson", "tag": r.get("tag", "harvest"),
             "title": "Learned ({}) / {}".format(r.get("tag") or "note", first[:70]),
             "text": r.get("text", ""), "src": r.get("source", "harvest")})

    if paths.feedback.exists():
        for line in paths.feedback.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                rec = json.loads(line)
            except Exception:
                continue
            add({"id": lesson_id(rec.get("text", ""), "F"), "kind": "feedback",
                 "tag": rec.get("tag", "feedback"),
                 "title": "Operator note: " + rec.get("tag", "note"),
                 "text": rec.get("text", ""), "src": "operator"})
    return docs


# --------------------------------------------------------------------------
# Indexes
# --------------------------------------------------------------------------
def build_doc_index(paths=None, store=None):
    paths = paths or _default_paths()
    docs = build_corpus(paths, store)
    df, doc_tokens = Counter(), []
    for d in docs:
        tf = Counter(tokenize(d["text"]))
        doc_tokens.append(tf)
        for term in tf:
            df[term] += 1
    n = max(1, len(docs))
    idf = {t: math.log((n + 1) / (c + 1)) + 1.0 for t, c in df.items()}
    vectors = []
    for tf in doc_tokens:
        vec = {term: (1 + math.log(c)) * idf.get(term, 0.0) for term, c in tf.items()}
        norm = math.sqrt(sum(v * v for v in vec.values())) or 1.0
        vectors.append({t: round(v / norm, 5) for t, v in vec.items()})
    payload = {"meta": {"docs": n, "terms": len(idf), "schema": 2},
               "idf": {t: round(v, 5) for t, v in idf.items()},
               "docs": [{k: d.get(k, "") for k in ("id", "kind", "tag", "title", "text", "src")}
                        for d in docs],
               "vectors": vectors}
    tmp = paths.doc_index.with_name(paths.doc_index.name + ".tmp")
    tmp.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    os.replace(str(tmp), str(paths.doc_index))
    return payload


def build_lookup_index(paths=None):
    """The original 18,744-record name/type/cost lookup layer."""
    paths = paths or _default_paths()
    by_name, by_key, by_type, records = {}, {}, defaultdict(list), []
    src = KP_CSV if KP_CSV.exists() else CSV_PATH
    if src.exists():
        with src.open(encoding="utf-8", errors="replace", newline="") as f:
            for row in csv.DictReader(f):
                name = (row.get("Name") or "").strip()
                typ = (row.get("Type") or "").strip()
                key = (row.get("Key") or "").strip() or normalize_key(name)
                idx = len(records)
                records.append({"name": name, "type": typ,
                                "cost": (row.get("Cost") or "").strip(), "key": key})
                by_name.setdefault(name, idx)
                if key:
                    by_key.setdefault(key, idx)
                if typ:
                    by_type[typ].append(idx)
    payload = {"records": records, "by_name": by_name, "by_key": by_key,
               "by_type": dict(by_type), "count": len(records)}
    paths.lookup_index.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    return payload


def build_db515_index(paths=None):
    paths = paths or _default_paths()
    db = PlatformDB(DB515, paths.db515_index, paths.db515_loadouts, paths.db515_weapons,
                    autobuild=False)
    if not catalog_has(DB515, "cmo_platform_lookup_corrected.csv"):
        return None
    return db.build()


def build_api_index(paths=None):
    paths = paths or _default_paths()
    api = ApiReference(KP, LIB, paths.api_index, paths.validated, autobuild=False)
    return api.build()


def build_all(paths=None):
    paths = paths or _default_paths()
    out = {"doc": build_doc_index(paths), "lookup": build_lookup_index(paths),
           "api": build_api_index(paths)}
    out["db515"] = build_db515_index(paths)
    return out


# rows in the build files look like:  { side="X", type="Ship", name="Y", ... dbid=123, loadoutid=456 ... }
_UNIT_ROW = re.compile(
    r'side\s*=\s*"(?P<side>[^"]+)"\s*,\s*type\s*=\s*"(?P<ptype>[^"]+)"\s*,\s*name\s*=\s*"(?P<name>[^"]+)"'
    r'(?P<rest>[^}]*?)dbid\s*=\s*(?P<dbid>\d+)(?P<tail>[^}]*)')
_LOADOUT = re.compile(r'loadoutid\s*=\s*(\d+)')


_MSG = re.compile(r"(?:MESSAGE=|error:\s*|ERROR\s*:\s*)([^|\n]{8,120})", re.IGNORECASE)


def _error_phrases(text):
    """Error messages quoted in a query ('MESSAGE=missing mission sub-type'):
    a doc that carries the same words verbatim is the best match there is."""
    out = []
    for m in _MSG.finditer(text or ""):
        p = re.sub(r"\s+", " ", m.group(1)).strip(" .:'\"")
        p = re.sub(r"'[^']*'|\"[^\"]*\"|\d+", "", p).strip()
        if len(p.split()) >= 3 and p.lower() not in out:
            out.append(p)
    return out[:4]


def _shape(text):
    """Token set of a chunk with fences and markup removed, for spotting the
    same code arriving twice (a reference section and the recipe extracted
    from it)."""
    t = re.sub(r"```[a-zA-Z]*", " ", text or "")
    return set(re.findall(r"[A-Za-z_][A-Za-z0-9_]*|\d+", t))


def dedupe_hits(hits, threshold=0.8, kept=None):
    """Drop hits whose content is substantially the same as an earlier one."""
    shapes = list(kept or [])
    out = []
    for h in hits:
        sh = _shape(h.get("text", ""))
        dup = False
        for k in shapes:
            if sh and k and len(sh & k) / float(len(sh | k)) >= threshold:
                dup = True
                break
        if not dup:
            out.append(h)
            shapes.append(sh)
    return out


def _codeonly(text):
    lines = text.splitlines()
    return "\n".join(lines[1:]) if len(lines) > 1 else text


class CmoRag:
    def __init__(self, autobuild=True, index_dir=None):
        self.paths = Paths(index_dir) if index_dir else _default_paths()
        p = self.paths
        self.lessons = LessonStore(p.lessons)
        self.rebuilt = []
        # a knowledge file edited since the last build is picked up here
        if autobuild and (_stale(p.doc_index, _DOC_SOURCES) or
                          (p.feedback.exists() and _stale(p.doc_index, [p.feedback]))):
            build_doc_index(p, self.lessons)
            self.rebuilt.append("doc")
        if autobuild and _stale(p.lookup_index, [KP_CSV, CSV_PATH]):
            build_lookup_index(p)
            self.rebuilt.append("lookup")
        if autobuild and _stale(p.api_index, _API_SOURCES):
            build_api_index(p)
            self.rebuilt.append("api")
        if autobuild and (DB515 / "cmo_platform_lookup_corrected.csv").exists() and \
                _stale(p.db515_index, _DB_SOURCES):
            build_db515_index(p)
            self.rebuilt.append("db515")
        self.doc = self._load_json(p.doc_index)
        if self.doc and self.doc.get("meta", {}).get("schema", 1) < 2 and autobuild:
            self.doc = build_doc_index(p, self.lessons)
        self.lk = self._load_json(p.lookup_index)
        self.dbx = PlatformDB(DB515, p.db515_index, p.db515_loadouts, p.db515_weapons,
                              autobuild=autobuild)
        self.api = ApiReference(KP, LIB, p.api_index, p.validated, autobuild=autobuild)
        self._index_texts()

    @staticmethod
    def _load_json(path):
        if path.exists():
            try:
                return json.loads(path.read_text(encoding="utf-8"))
            except Exception:
                return None
        return None

    def audit(self):
        """Prove the knowledge base is complete and indexed. Returns
        (ok, lines). Checks every source file, that every section and code
        block of the v3 library is in the index, that the lookup layer holds
        every CSV row, and reports the API, catalog and lesson counts."""
        lines, ok = [], True
        for name, path in KNOWLEDGE_FILES:
            if _have(path):
                lines.append("ok       {:38s} {}".format(name, _where(path)))
            else:
                ok = False
                lines.append("MISSING  {:38s} {}".format(name, path))
        for name, path in OPTIONAL_FILES:
            lines.append("{:8s} {:38s} {}".format("ok" if _have(path) else "optional", name,
                                                  "" if _have(path) else
                                                  "(cmo_db515_stage4_scanner.py writes it)"))
        for name, path in EXAMPLE_FILES:
            lines.append("{:8s} {:38s} {}".format("ok" if path.exists() else "optional", name,
                                                  "" if path.exists() else "(guide or example)"))
        alltext = "\n".join(d["text"] for d in (self.doc or {}).get("docs", []))
        if MD_PATH.exists():
            v3 = MD_PATH.read_text(encoding="utf-8", errors="replace")
            ch = _chunk_markdown(v3)
            miss = [h for h, b in ch if b.strip() not in alltext]
            blocks = [b.strip() for b in re.findall(r"```[a-zA-Z]*[ \t]*\r?\n(.*?)```", v3, re.DOTALL)
                      if b.strip()]
            man = set()
            if MANIFEST.exists():
                man = {m.get("code", "").strip() for m in json.loads(MANIFEST.read_text(encoding="utf-8"))}
            bmiss = [b for b in blocks if b not in man and b not in alltext]
            ok = ok and not miss and not bmiss
            lines.append("v3 library sections indexed: {}/{}{}".format(
                len(ch) - len(miss), len(ch), "" if not miss else "  missing: " + "; ".join(miss[:5])))
            lines.append("v3 library code blocks in recipes or index: {}/{}".format(
                len(blocks) - len(bmiss), len(blocks)))
        src = KP_CSV if KP_CSV.exists() else CSV_PATH
        if src.exists():
            with src.open(encoding="utf-8", errors="replace", newline="") as f:
                n = sum(1 for _ in csv.DictReader(f))
            have = (self.lk or {}).get("count", 0)
            ok = ok and have == n
            lines.append("lookup layer records: {:,d} of {:,d} CSV rows".format(have, n))
        if self.api.ok:
            m = self.api.idx["meta"]
            lines.append("API reference: {} symbols, {} examples, {} validated call shapes".format(
                m["symbols"], m["examples"], sum(len(v) for v in self.api._load_validated()[0].values())))
        else:
            ok = False
            lines.append("API reference: not built")
        if self.dbx.ok:
            m = self.dbx.idx["meta"]
            lines.append(self.dbx.label + " catalog: {:,d} platforms, {:,d} aircraft, {:,d} loadouts, {:,d} weapon rows; "
                         "unresolved codes {}".format(m["platforms"], m["aircraft_with_loadouts"],
                                                      m.get("loadouts", 0), m.get("weapon_rows", 0),
                                                      m.get("unresolved") or "none"))
        st = self.lessons.stats()
        cur = sum(1 for d in (self.doc or {}).get("docs", []) if d["id"].startswith("C-"))
        cur_u = len(getattr(self, "_untested_curated", ()))
        lines.append("lessons: {} curated ({} marked UNTESTED); store: {} verified, {} untested, "
                     "{} known false".format(cur, cur_u, st.get("verified", 0),
                                             st.get("hypothesis", 0), st.get("disproven", 0)))
        lines.append("doc index: {} chunks{}".format(
            (self.doc or {}).get("meta", {}).get("docs", 0),
            ", rebuilt now: " + ", ".join(self.rebuilt) if self.rebuilt else ""))
        return ok, lines

    def _index_texts(self):
        self._text_by_id = {}
        self._untested_curated = set()
        for d in (self.doc or {}).get("docs", []):
            if d.get("kind") in ("lesson", "feedback"):
                self._text_by_id[d["id"]] = d["text"]
                if d.get("src") == "curated_untested":
                    self._untested_curated.add(d["id"])

    def rebuild_docs(self):
        self.doc = build_doc_index(self.paths, self.lessons)
        self._index_texts()
        return self.doc

    # legacy attribute: the old code read rag.db["platforms"] directly
    @property
    def db(self):
        return self.dbx.idx

    # ---- DB3000 v515 catalog (compatible API) ----
    def platform(self, ptype, dbid):
        return self.dbx.platform(ptype, dbid)

    def find_platform(self, name, ptype=None, country=None):
        return self.dbx.find(name, ptype=ptype, country=country)

    def loadouts_for(self, aircraft_dbid):
        """{loadout_id: full loadout name}. Never truncated."""
        return self.dbx.loadout_names(aircraft_dbid)

    def validate_pairing(self, aircraft_dbid, loadout_id):
        return self.dbx.validate_pairing(aircraft_dbid, loadout_id)

    def _side_countries(self, side):
        """Catalog operator names a side is named after: 'United States',
        'USA', 'Israel Defense Forces' -> Israel. Empty for 'Blue'."""
        cache = getattr(self, "_side_cache", None)
        if cache is None:
            cache = self._side_cache = {}
        if side in cache:
            return cache[side]
        st = set(toks(side))
        hits = []
        for c, _n in self.dbx.countries():
            if c.lower() in GENERIC_OPERATORS or c.startswith("code "):
                continue
            ct = [t for t in toks(c) if not t.isdigit()]
            if (ct and set(ct) <= st) or match_country(side, c):
                hits.append(c)
        cache[side] = hits
        return hits

    def validate_lua_units(self, code):
        """Scan a build script's unit rows and return warnings. Non-blocking:
        the author decides. Catches unknown DBIDs for the type, wrong-nation
        variants for any side named after a country, hypothetical and
        deprecated entries, loadouts that do not belong to the airframe and
        unarmed loadouts on combatant sides."""
        warns = []
        if not self.dbx.ok or not code:
            return warns
        for m in _UNIT_ROW.finditer(code):
            side, ptype, name, dbid = m.group("side"), m.group("ptype"), m.group("name"), int(m.group("dbid"))
            rec = self.platform(ptype, dbid)
            if rec is None:
                warns.append("UNKNOWN DBID {}:{} for '{}' ({})".format(ptype, dbid, name, side))
                continue
            if rec["hypothetical"]:
                warns.append("HYPOTHETICAL entry {}:{} '{}' used for '{}'".format(
                    ptype, dbid, rec["name"], name))
            if rec["deprecated"]:
                warns.append("DEPRECATED entry {}:{} '{}' used for '{}'".format(
                    ptype, dbid, rec["name"], name))
            c = (rec["country"] or "")
            if c.lower() not in GENERIC_OPERATORS and not c.startswith("code "):
                want = self._side_countries(side)
                if want and c not in want:
                    warns.append("WRONG NATION {}:{} '{}' is {} / {} but assigned to {} as '{}'".format(
                        ptype, dbid, rec["name"], rec["country"], rec["service"], side, name))
            if rec["type"] == "Aircraft":
                lm = _LOADOUT.search(m.group("tail") or "") or _LOADOUT.search(m.group("rest") or "")
                if lm:
                    lo = int(lm.group(1))
                    if not self.validate_pairing(dbid, lo):
                        warns.append("LOADOUT {} is not valid for airframe {}:{} '{}' ('{}')".format(
                            lo, ptype, dbid, rec["name"], name))
                    elif lo in (3, 4) and not any(w in side.lower() for w in NEUTRAL_SIDE_WORDS):
                        warns.append("UNARMED loadout {} (Reserve/Maintenance) on '{}'; an "
                                     "AI-flown aircraft with this will not sortie".format(lo, name))
        return warns

    # ---- doc retrieval ----
    def query(self, text, k=6, kinds=None, exclude=None):
        if not self.doc:
            return []
        idf = self.doc["idf"]
        tf = Counter(tokenize(text))
        qv = {t: (1 + math.log(c)) * idf.get(t, 0.0) for t, c in tf.items()}
        norm = math.sqrt(sum(v * v for v in qv.values())) or 1.0
        qv = {t: v / norm for t, v in qv.items()}
        syms = set(API_PATTERN.findall(text or ""))
        phrases = [p.lower() for p in _error_phrases(text)]
        scored = []
        for d, vec in zip(self.doc["docs"], self.doc["vectors"]):
            if kinds and d["kind"] not in kinds:
                continue
            if exclude and d["id"] in exclude:
                continue
            s = sum(qv.get(t, 0.0) * w for t, w in vec.items())
            if s <= 0:
                continue
            # exact API symbols outrank loosely related text
            for sym in syms:
                if sym in d["title"]:
                    s += 0.25
                elif sym in d["text"]:
                    s += 0.08
            if phrases:
                low = d["text"].lower()
                s += 0.3 * sum(1 for p in phrases if p in low)
            scored.append((s, d))
        scored.sort(key=lambda x: x[0], reverse=True)
        return [dict(d, score=round(s, 4)) for s, d in scored[:k]]

    @staticmethod
    def _clip(text, n):
        """Slice without leaving a code fence open."""
        t = text[:n]
        if t.count("```") % 2:
            t += "\n```"
        return t

    def pinned_rules(self, profile="design"):
        path = KP_PINNED_COMMANDER if profile == "commander" else KP_PINNED
        if path.exists():
            return path.read_text(encoding="utf-8", errors="replace").strip()
        return ""

    @staticmethod
    def _lesson_visible(doc, profile, side):
        """Play-harvested lessons are tagged play:<side>:... and are visible
        only to that side's commander. Design sees everything."""
        tag = doc.get("tag", "") or ""
        if tag.startswith("play:"):
            if profile != "commander":
                return True
            owner = tag.split(":")[1] if ":" in tag else ""
            return bool(side) and owner == side
        if profile == "commander":
            return any(t in tag for t in COMMANDER_LESSON_TAGS)
        return True

    # ---- lesson status ----
    def lesson_status(self, doc_or_id):
        if isinstance(doc_or_id, dict):
            lid, kind = doc_or_id.get("id", ""), doc_or_id.get("kind", "")
        else:
            lid, kind = str(doc_or_id), ""
        st = self.lessons.status_of(lid)
        if st:
            return st
        if isinstance(doc_or_id, dict) and doc_or_id.get("src") == "curated_untested":
            return "hypothesis"
        if lid in getattr(self, "_untested_curated", ()):
            return "hypothesis"
        if kind == "feedback" or lid.startswith(("F-", "C-")):
            return "verified"
        return "hypothesis"

    def lesson_label(self, doc):
        lid = doc.get("id", "")
        st = self.lesson_status(doc)
        rec = self.lessons.get(lid) or {}
        lab = STATUS_LABEL[st]
        if lid.startswith("C-") and st == "hypothesis" and lid in self._untested_curated:
            lab += " curated"
        if st == "verified":
            if lid.startswith("C-"):
                lab += " curated"
            elif lid.startswith("F-"):
                lab = "OPERATOR"
        if st == "hypothesis" and int(rec.get("contested", 0)):
            lab += ", contested x{}".format(rec["contested"])
        if rec.get("conflicts"):
            lab += ", conflicts with " + ", ".join(rec["conflicts"][:2])
        return "{} {}".format(lab, lid)

    def _lesson_line(self, d, width=320):
        st = self.lesson_status(d)
        rec = self.lessons.get(d["id"]) or {}
        text = re.sub(r"\s+", " ", d.get("text", "")).strip()
        line = "[{}] {}".format(self.lesson_label(d), text[:width])
        if st == "disproven" and rec.get("reason"):
            line += "  (refuted: {})".format(rec["reason"][:160])
        return line

    def lesson_lines_for(self, needle, k=5, profile="design", side=None, statuses=None):
        """Lessons that mention a symbol or wrapper, verified first."""
        if not self.doc:
            return []
        low = needle.lower()
        hits = []
        for d in self.doc["docs"]:
            if d["kind"] not in ("lesson", "feedback") or low not in d["text"].lower():
                continue
            if not self._lesson_visible(d, profile, side):
                continue
            st = self.lesson_status(d)
            if statuses and st not in statuses:
                continue
            hits.append((-{"verified": 2, "hypothesis": 1, "disproven": 0}[st], d))
        hits.sort(key=lambda x: x[0])
        return [self._lesson_line(d) for _s, d in hits[:k]]

    # ---- retrieval ----
    def retrieve(self, task, k_recipes=5, k_docs=3, max_chars=6000, k_lessons=4,
                 profile="design", side=None, plan=None, planner=None, cycle=None,
                 focus_symbols=None, k_false=3, k_api=None):
        """Assemble the grounding block for a prompt. Returns (text, meta).

        Order: pinned rules, stall notice, exact API reference for the
        symbols in play, lessons (verified first, untested labelled), known
        false claims, one-line signatures for every symbol the selected
        recipes call, recipes, reference notes, and the relevant items left
        out because the conversation already has them.

        Novelty: anything supplied within the planner's resend window, and at
        level 1 or higher anything the failing streak already received, is
        not resent. What replaces it must still clear a relevance floor, so a
        stall never fills the prompt with unrelated text.
        """
        plan = dict(plan or {})
        level = max(0, min(3, int(plan.get("level", 0))))
        exclude = set(plan.get("exclude_ids") or ())
        resend = planner.resend_after if planner else 0
        api_resend = planner.api_resend_after if planner else 0

        focus = []
        for s in list(plan.get("focus_symbols") or []) + list(focus_symbols or []):
            if s and s not in focus:
                focus.append(s)
        q = task or ""
        if level >= 1 and plan.get("focus_fields"):
            q += "\n" + " ".join(plan["focus_fields"])
        if level >= 2 and focus:
            fam = []
            for s in focus[:3]:
                fam += self.api.family(s, 6) if self.api.ok else []
            q += "\n" + " ".join(focus * 2 + fam)
        budget = int(max_chars * (1.0, 1.25, 1.6, 2.0)[level])
        k_docs_e = k_docs + (1 if level >= 1 else 0) + (2 if level >= 2 else 0)
        k_rec_e = k_recipes + (2 if level >= 2 else 0)
        n_api = k_api if k_api is not None else (2, 3, 4, 4)[level]
        if profile == "commander" and k_api is None:
            n_api = 1 if focus else 0
        floor = (0.35, 0.3, 0.25, 0.2)[level]

        skipped = []        # (kind, score, title, id, cycle) relevant but already sent
        stale_text = {}     # id -> text of those items, for the error reminder
        supplied = []       # (id, title) placed in this prompt

        def sent_before(doc_id, window):
            """Cycle a doc was sent in, if it must not be resent now."""
            if doc_id in exclude:
                rec = planner.supplied.get(doc_id) if planner is not None else None
                return rec["cycle"] if rec else -1
            if planner is not None:
                return planner.supplied_within(doc_id, cycle, window)
            return None

        def pick(cands, k, window):
            """Fresh, relevant candidates; remember the relevant stale ones."""
            if not cands:
                return []
            top = max(d["score"] for d in cands)
            out = []
            for d in cands:
                if d["score"] < top * floor:
                    continue
                c = sent_before(d["id"], window)
                if c is not None:
                    skipped.append((d["kind"], d["score"], d["title"], d["id"], c))
                    stale_text[d["id"]] = d.get("text", "")
                    continue
                out.append(d)
                if len(out) >= k:
                    break
            return out

        head = ["## RETRIEVED CMO CONTEXT (local library only; do NOT search online)"]
        pinned = self.pinned_rules(profile)
        if pinned:
            head.append("\n### PINNED RULES (apply every {})\n".format(
                "turn" if profile == "commander" else "cycle") + pinned)

        api_parts, api_names = [], []
        if self.api.ok:
            for s in focus[:n_api]:
                exact = self.api.resolve(s)
                did = "api:" + (exact or s)
                title = "API " + (exact or s)
                prev = sent_before(did, api_resend) if exact else None
                if prev is not None:
                    skipped.append(("api", 9.0, title, did, prev))
                    # already in the conversation: go deeper instead of resending
                    if level >= 1:
                        did2 = "api-ex:" + exact
                        if sent_before(did2, api_resend) is None:
                            api_parts.append("\n" + self.api.render_examples(exact, limit=5))
                            supplied.append((did2, "EXAMPLES " + exact))
                            api_names.append(exact)
                    continue
                lessons = self.lesson_lines_for(exact or s, k=4, profile=profile, side=side)
                api_parts.append("\n" + self.api.render(s, full=False, lessons=lessons,
                                                        max_examples=1 if level else 0))
                supplied.append((did, title))
                api_names.append(exact or s)

        cand = [d for d in self.query(q, k=80, kinds={"lesson", "feedback"})
                if self._lesson_visible(d, profile, side)]
        live, false_c = [], []
        for d in cand:
            st = self.lesson_status(d)
            if st == "disproven":
                false_c.append(d)
                continue
            rec = self.lessons.get(d["id"]) or {}
            live.append(dict(d, score=d["score"] * STATUS_WEIGHT[st] *
                             (0.8 ** int(rec.get("contested", 0)))))
        live.sort(key=lambda d: d["score"], reverse=True)
        lessons = pick(live, k_lessons, resend)
        n_false = k_false if (level or profile != "commander") else 1
        false = [d for d in pick([d for d in false_c if d["score"] >= 0.06], n_false, resend)]

        rcand = self.query(q, k=80, kinds={"recipe"})
        if profile == "commander":
            rcand = [r for r in rcand
                     if r.get("tag") not in ("sim_control", "scenario_state", "events")]
        recipes = dedupe_hits(pick(rcand, k_rec_e * 2, resend))[:k_rec_e]
        docs = dedupe_hits(pick(self.query(q, k=80, kinds={"doc"}), k_docs_e * 3, resend),
                           kept=[_shape(r["text"]) for r in recipes])[:k_docs_e]

        if level:
            # point back at what was already sent and is still the best match
            plan = dict(plan)
            # the best stale item of each kind: exact API first, then the
            # top lesson, recipe and reference note
            best = {}
            for kind, sc, t, i, c in skipped:
                k2 = "lesson" if kind == "feedback" else kind
                if k2 not in best or sc > best[k2][0]:
                    best[k2] = (sc, t, i, c)
            plan["reread"] = ["{} [{}] (cycle {})".format(best[k][1], best[k][2], best[k][3])
                              for k in ("api", "lesson", "recipe", "doc") if k in best]
            head.append("\n" + RetrievalPlanner.notice(plan))

        lesson_parts = ["\n### LESSON [{}] {}\n{}".format(
            self.lesson_label(d), d["title"], self._clip(d["text"], 600)) for d in lessons]
        false_part = ""
        if false:
            false_part = "\n### KNOWN FALSE (disproven on this build; do not rely on these)\n" + \
                "\n".join("- " + self._lesson_line(d, 220) for d in false)

        def signatures(recipe_list):
            if not self.api.ok:
                return ""
            used = []
            for r in recipe_list:
                for s2 in API_PATTERN.findall(r["text"]):
                    if s2 not in used and s2 not in api_names:
                        used.append(s2)
            for s2 in reversed(focus):
                if s2 not in used and s2 not in api_names:
                    used.insert(0, s2)
            sigs = []
            for s2 in used[:12]:
                exact = self.api.resolve(s2)
                sigs.append("- {}  NOT IN THE LOCAL INDEX".format(s2) if not exact
                            else "- " + self.api.render_signature(exact))
            if not sigs:
                return ""
            return ("\n### API SIGNATURES (exact; ask BRIDGE_QUERY: API <symbol> "
                    "for the full reference)\n" + "\n".join(sigs))

        # an item already sent that quotes the very error just reported is
        # the most useful thing to point back at: name it with the passage
        err_part = ""
        phrases = [p.lower() for p in _error_phrases(q)]
        if phrases and skipped:
            rows = []
            for kind, _sc, t, i, c in sorted(skipped, key=lambda x: -x[1]):
                low = stale_text.get(i, "").lower()
                hit = next((p for p in phrases if p in low), None)
                if not hit:
                    continue
                k = low.find(hit)
                txt = re.sub(r"\s+", " ", stale_text[i][max(0, k - 160):k + len(hit) + 160]).strip()
                rows.append("- {} [{}] (cycle {}): ...{}...".format(t[:90], i, c, txt))
                if len(rows) >= 2:
                    break
            if rows:
                err_part = ("\n### ALREADY SENT AND QUOTES THIS ERROR (passage only; the full "
                            "item is earlier in this conversation)\n" + "\n".join(rows))

        recipe_parts = ["\n### RECIPE [{}] {}\n```lua\n{}\n```".format(
            d["tag"], d["title"], _codeonly(d["text"])) for d in recipes]
        doc_parts = ["\n### NOTE [{}] {}\n{}".format(d["kind"], d["title"],
                                                       self._clip(d["text"], 1200)) for d in docs]

        # assemble within budget at part boundaries; head and the first API
        # block always fit; lessons take at most half of what remains
        block = list(head)
        used_chars = sum(len(x) + 1 for x in block)
        if api_parts:
            block.append(api_parts[0])
            used_chars += len(api_parts[0]) + 1
        rest_budget = max(1500, budget - used_chars)
        state = {"lused": 0, "used": 0}
        lesson_cap = rest_budget // 2
        placed_ids = set()

        def place(part, did=None, title=None, lesson=False):
            n = len(part) + 1
            if lesson and state["lused"] + n > lesson_cap:
                return False
            if state["used"] + n > rest_budget:
                return False
            block.append(part)
            state["used"] += n
            if lesson:
                state["lused"] += n
            if did:
                placed_ids.add(did)
                supplied.append((did, title or did))
            return True

        if err_part:
            place(err_part)
        for p in api_parts[1:]:
            place(p)
        for d, p in zip(lessons, lesson_parts):
            place(p, d["id"], d["title"], lesson=True)
        if false_part and place(false_part):
            for d in false:
                supplied.append((d["id"], d["title"]))
        # recipes that fit decide the signature list; the list goes in front
        # of them and its room is reserved first
        sig_room = 1400
        rest_budget -= sig_room
        sig_at = len(block)
        placed_recipes = []
        for d, p in zip(recipes, recipe_parts):
            if place(p, d["id"], d["title"]):
                placed_recipes.append(d)
        rest_budget += sig_room
        sig_part = signatures(placed_recipes)
        if sig_part and len(sig_part) <= sig_room + max(0, rest_budget - state["used"]):
            block.insert(sig_at, sig_part)
            state["used"] += len(sig_part) + 1
        for d, p in zip(docs, doc_parts):
            place(p, d["id"], d["title"])
        if skipped and not level:
            seen_t, items = set(), []
            for _k, _s, t, i, c in sorted(skipped, key=lambda x: -x[1]):
                if t not in seen_t:
                    seen_t.add(t)
                    items.append("{} (cycle {})".format(t, c))
            place("\n### ALREADY IN THIS CONVERSATION (relevant, not resent)\n" +
                  "; ".join(items[:10]) +
                  "\nAsk with BRIDGE_QUERY if one of these has scrolled out of reach.")
        text = "\n".join(block)
        meta = {"level": level, "ids": supplied,
                "lesson_ids": [d["id"] for d in lessons if d["id"] in placed_ids],
                "api": api_names, "skipped": len(skipped),
                "hits": re.findall(r"^#+\s*(.+)$", text, re.MULTILINE)[:10]}
        return text, meta

    def retrieve_context(self, task, k_recipes=5, k_docs=3, max_chars=6000,
                         k_lessons=4, profile="design", side=None, **kw):
        """Compatible entry point: the grounding text only."""
        return self.retrieve(task, k_recipes=k_recipes, k_docs=k_docs, max_chars=max_chars,
                             k_lessons=k_lessons, profile=profile, side=side, **kw)[0]

    # ---- on-demand queries ----
    def answer_queries(self, queries, planner=None, cycle=None, profile="design", side=None,
                       page_size=40, inventory_limit=3):
        """Answer parsed BRIDGE_QUERY lines. Returns (text, meta)."""
        if isinstance(queries, str):
            queries = parse_queries(queries)
        blocks, kinds, repeats = [], Counter(), 0
        for i, q in enumerate(queries or [], 1):
            if planner is not None and "again" not in q["flags"]:
                c = planner.query_seen(q["key"], cycle)
                if c is not None:
                    repeats += 1
                    blocks.append("### Q{} {}\nAlready answered in cycle {}; that answer is "
                                  "above in this conversation. Add 'again' to the query to "
                                  "resend it.".format(i, q["raw"], c))
                    continue
            try:
                body = self._answer_one(q, profile, side, page_size, inventory_limit)
            except Exception as ex:                       # never end a run on a query
                body = "query failed ({}): {}".format(type(ex).__name__, ex)
            blocks.append("### Q{} {}\n{}".format(i, q["raw"], body))
            kinds[q["kind"]] += 1
            if planner is not None:
                planner.note_query(q["key"], cycle)
        text = ("## QUERY RESULTS (exact answers from the local library to your "
                "BRIDGE_QUERY lines)\n" + "\n\n".join(blocks)) if blocks else ""
        return text, {"answered": sum(kinds.values()), "repeats": repeats, "kinds": dict(kinds)}

    def _answer_one(self, q, profile, side, page_size, inventory_limit):
        k, a, o, full = q["kind"], q["args"].strip(), q["opts"], ("full" in q["flags"] or "all" in q["flags"])
        api = self.api
        if k == "HELP":
            return QUERY_HELP
        if k in ("API", "SIG", "EXAMPLES"):
            names = [x for x in re.split(r"[,\s]+", a) if x] or []
            if not names:
                return "Name a symbol, e.g. BRIDGE_QUERY: API ScenEdit_SetUnit"
            out = []
            for n in names[:6]:
                n = n.strip("()")
                if k == "SIG":
                    out.append(api.render_signature(n))
                elif k == "EXAMPLES":
                    out.append(api.render_examples(n))
                else:
                    out.append(api.render(n, full=full,
                                          lessons=self.lesson_lines_for(n, k=6, profile=profile, side=side)))
            return "\n\n".join(out)
        if k == "PROPS":
            name = re.sub(r"(?i)\bwrapper\b", "", a).strip() or "Unit"
            return api.render_wrapper(name, lessons=self.lesson_lines_for(
                name, k=5, profile=profile, side=side) if len(name) > 3 else None)
        if k == "PARAMS":
            return api.render_selector(a.strip("()"))
        if k == "ENUM":
            return api.render_enum(a)
        if k == "SYMBOLS":
            hits = api.symbols_matching(a)
            if not hits:
                return "No known symbol matches '{}'. Families: ScenEdit_, VP_, Tool_, UI_, World_.".format(a)
            marks = []
            for s in hits[:250]:
                _k, env, _ab, pro = api.status(s)
                marks.append(s + ("*" if pro else "") + ("" if env else "?"))
            return ("{} symbol(s). * = Professional Edition only, ? = not confirmed in this build\n"
                    .format(len(hits)) + ", ".join(marks))
        if k == "RECIPE":
            hits = dedupe_hits(self.query(a, k=12, kinds={"recipe"}))[:6 if full else 4]
            if not hits:
                return "No recipe matches '{}'.".format(a)
            return "\n".join("RECIPE [{}] {}\n```lua\n{}\n```".format(
                d["tag"], d["title"], _codeonly(d["text"])) for d in hits)
        if k == "SEARCH":
            hits = dedupe_hits([d for d in self.query(a, k=16)
                                if d["kind"] not in ("lesson", "feedback")
                                or self._lesson_visible(d, profile, side)])[:8 if full else 6]
            out = []
            for d in hits:
                if d["kind"] in ("lesson", "feedback"):
                    out.append("LESSON " + self._lesson_line(d, 600))
                else:
                    out.append("{} [{}] {}\n{}".format(d["kind"].upper(), d["tag"], d["title"],
                                                       self._clip(d["text"], 2400 if full else 1000)))
            return "\n\n".join(out) or "Nothing in the library matches '{}'.".format(a)
        if k == "LESSONS":
            want = (o.get("status") or "all").lower()
            statuses = None if want in ("all", "") else {
                "verified": {"verified"}, "hypothesis": {"hypothesis"}, "untested": {"hypothesis"},
                "disproven": {"disproven"}, "false": {"disproven"}}.get(want)
            if a:
                cand = self.query(a, k=30, kinds={"lesson", "feedback"})
            else:
                cand = [d for d in (self.doc or {}).get("docs", []) if d["kind"] in ("lesson", "feedback")]
            cand = [d for d in cand if self._lesson_visible(d, profile, side)]
            if statuses:
                cand = [d for d in cand if self.lesson_status(d) in statuses]
            st = self.lessons.stats()
            head = "store: {} verified, {} untested, {} known false (harvested); plus curated and operator notes".format(
                st.get("verified", 0), st.get("hypothesis", 0), st.get("disproven", 0))
            return head + "\n" + ("\n".join("- " + self._lesson_line(d, 500) for d in cand[:20])
                                  or "No lesson matches.")
        if k in ("DB", "DBID", "LOADOUTS", "LOADOUT", "COUNTRIES", "SERVICES"):
            if not self.dbx.ok:
                return "The DB3000 catalog is not available (knowledge_pack/db515 missing)."
            return self._answer_db(k, a, o, full, page_size, inventory_limit)
        return QUERY_HELP

    def _inventory(self, rec):
        lines, legend = self.dbx.fmt_loadouts(rec["dbid"])
        out = ["LOADOUT INVENTORY for {} ({} loadouts, complete):".format(
            self.dbx.fmt(rec), len(lines))]
        out += ["  " + l for l in lines] or ["  none"]
        if legend:
            out.append("  mission profiles: " + " | ".join(legend))
        return "\n".join(out)

    def _answer_db(self, k, a, o, full, page_size, inventory_limit):
        db = self.dbx
        page = max(1, int(o.get("page", "1") or 1)) if str(o.get("page", "1")).isdigit() else 1
        if k == "COUNTRIES":
            rows = db.countries(a)
            return "{} operator country name(s):\n".format(len(rows)) + "; ".join(
                "{} ({})".format(c, n) for c, n in rows)
        if k == "SERVICES":
            rows = db.services(a)
            return "{} service name(s):\n".format(len(rows)) + "; ".join(
                "{} ({})".format(c, n) for c, n in rows)
        if k == "DBID":
            m = re.match(r"^\s*([A-Za-z]+)\s*[:=]\s*(\d+)\s*$", a)
            ptype = o.get("type")
            if m:
                ptype, num = m.group(1), int(m.group(2))
            else:
                nums = re.findall(r"\d+", a)
                if not nums:
                    return "Give a DBID, e.g. DBID 5456 or DBID Aircraft:5456"
                num = int(nums[0])
            rows = db.by_dbid(num, ptype)
            if not rows:
                return "No platform has DBID {}{}. DBIDs are namespaced per type.".format(
                    num, " as " + ptype if ptype else " in any type")
            out = ["{} platform(s) with DBID {} (DBIDs are namespaced per type):".format(len(rows), num)]
            out += ["- " + db.fmt(r) for r in rows]
            for r in rows:
                if r["type"] == "Aircraft":
                    out.append(self._inventory(r))
            return "\n".join(out)
        if k == "LOADOUT":
            nums = re.findall(r"\d+", a)
            if not nums:
                return "Give a loadout DBID, e.g. LOADOUT 16934"
            lo = db.loadout(int(nums[0]))
            if not lo:
                return "No loadout {} in the {} catalog.".format(nums[0], self.dbx.label)
            owners = db.owners(lo["id"])
            line = "{id} | {n} | role={r} | {t} | {w} | combat_radius={cr} | time_on_station={ts}".format(**lo)
            out = ["LOADOUT " + line, "mission profile: " + (lo.get("profile") or "-")]
            if lo.get("weapons"):
                out.append("weapons: " + "; ".join("{} x{} [w{}]".format(w[1], w[2], w[0])
                                                    for w in lo["weapons"]))
            start = (page - 1) * page_size
            out.append("carried by {} airframe(s){}:".format(
                len(owners), "" if len(owners) <= page_size else
                ", page {} of {}".format(page, -(-len(owners) // page_size))))
            for ac in owners[start:start + page_size]:
                r = db.platform("Aircraft", ac)
                if r:
                    out.append("- " + db.fmt(r))
            if start + page_size < len(owners):
                out.append("... {} more: repeat with page={}".format(
                    len(owners) - start - page_size, page + 1))
            return "\n".join(out)
        if k == "LOADOUTS":
            nums = re.fullmatch(r"\s*(?:Aircraft\s*[:=]\s*)?(\d+)\s*", a or "")
            if nums:
                r = db.platform("Aircraft", int(nums.group(1)))
                if not r:
                    return "No aircraft with DBID {}. Use DBID {} to see other types.".format(
                        nums.group(1), nums.group(1))
                recs = [r]
            else:
                recs, _info = db.search(a, ptype="Aircraft", country=o.get("country"),
                                        service=o.get("service"), match=o.get("match", "auto"))
                if not recs:
                    return "No aircraft named '{}'. Try DB {} type=Aircraft match=fuzzy".format(a, a)
                if len(recs) > 1:
                    return ("{} aircraft match; name one by DBID (LOADOUTS <dbid>):\n".format(len(recs))
                            + "\n".join("- " + db.fmt(r) for r in recs[:page_size]))
            role = o.get("role")
            lines, legend = db.fmt_loadouts(recs[0]["dbid"], role=role)
            out = ["LOADOUT INVENTORY for {}{} ({} loadouts, complete):".format(
                db.fmt(recs[0]), " role~" + role if role else "", len(lines))]
            out += ["  " + l for l in lines] or ["  none"]
            if legend:
                out.append("  mission profiles: " + " | ".join(legend))
            return "\n".join(out)

        # DB search
        hyp = str(o.get("hyp", "1")).lower() not in ("0", "no", "false", "n")
        dep = str(o.get("dep", "1")).lower() not in ("0", "no", "false", "n")
        rows, info = db.search(a, match=o.get("match", "auto"), ptype=o.get("type"),
                               country=o.get("country"), service=o.get("service"),
                               year=o.get("year"), active=o.get("active"),
                               include_hypothetical=hyp, include_deprecated=dep)
        if not rows:
            out = ["No {} match for '{}'{}.".format(self.dbx.label,
                a, (" with " + ", ".join(info["filters"])) if info["filters"] else "")]
            near, _ = db.search(a) if a else ([], {})
            if near:
                out.append("Nearest names (filters ignored): " + "; ".join(
                    "{}:{} {} ({})".format(r["type"], r["dbid"], r["name"], r["country"])
                    for r in near[:10]))
            if o.get("country"):
                cs = db.countries(o["country"][:4])
                if cs:
                    out.append("Operator names like '{}': {}".format(
                        o["country"], "; ".join(c for c, _n in cs[:12])))
            return "\n".join(out)
        pages = -(-len(rows) // page_size)
        page = min(page, pages)
        start = (page - 1) * page_size
        shown = rows[start:start + page_size]
        out = ["{} match(es) [match: {}{}]; page {} of {}".format(
            len(rows), info["match"] or "auto",
            (", " + ", ".join(info["filters"])) if info["filters"] else "", page, pages)]
        for r in shown:
            line = "- " + db.fmt(r)
            if r["type"] == "Aircraft":
                line += " | loadouts: {}".format(len(db.loadout_ids(r["dbid"])))
            out.append(line)
        if start + page_size < len(rows):
            out.append("... {} more: repeat with page={}, or narrow with type= country= "
                       "service= year= active=".format(len(rows) - start - page_size, page + 1))
        if info.get("excluded_unknown_year"):
            out.append("{} entr(ies) with no recorded year were left out by the year filter."
                       .format(info["excluded_unknown_year"]))
        aircraft = [r for r in shown if r["type"] == "Aircraft"]
        if aircraft and (len(aircraft) <= inventory_limit or full):
            for r in aircraft:
                out.append(self._inventory(r))
        elif aircraft:
            out.append("Complete loadout inventories: BRIDGE_QUERY: LOADOUTS <aircraft dbid>")
        return "\n".join(out)

    # ---- learning ----
    def _resolve_text(self, lid):
        return self._text_by_id.get(lid)

    def harvest_findings(self, code="", output=""):
        return harvest_findings(code, output)

    def ingest_findings(self, findings, session=None, cycle=None, tag_prefix="", rebuild=True):
        """Apply harvested findings. Returns (Counter of actions, log list)."""
        acts, log = self.lessons.ingest_findings(findings, session=session, cycle=cycle,
                                                 tag_prefix=tag_prefix,
                                                 resolve_text=self._resolve_text)
        if rebuild and (acts.get("new") or acts.get("conflict")):
            self.rebuild_docs()
        return acts, log

    def mark_contested(self, lesson_ids, symbols, session=None, cycle=None):
        return self.lessons.mark_contested(lesson_ids, symbols, session, cycle)

    def record_validated(self, code, session="", cycle=None):
        if not self.api.ok:
            return 0
        return self.api.record_validated(code, session=session, cycle=cycle)

    # compatible learning API -------------------------------------------------
    def harvest_lessons(self, *texts):
        """Old shape: list of (tag, text). Treats the first text as code and
        the second as output when two are given."""
        code = texts[0] if texts else ""
        output = texts[1] if len(texts) > 1 else ""
        if len(texts) == 1:
            # a single blob: count it as output so bare RAG_NOTE lines qualify
            output, code = code, code
        return [(f["tag"], f["text"]) for f in harvest_findings(code, output) if f["text"]]

    def ingest_lesson(self, text, tag="harvest", rebuild=False, status="hypothesis",
                      kind="cli"):
        rec, action = self.lessons.apply(text=text, status=status, tag=tag, source=kind,
                                         kind=kind)
        if rebuild and action in ("new", "conflict"):
            self.rebuild_docs()
        return action in ("new", "conflict")

    def ingest_many(self, pairs):
        new = 0
        for tag, text in pairs:
            _rec, action = self.lessons.apply(text=text, status="hypothesis", tag=tag,
                                              kind="code")
            new += action in ("new", "conflict")
        if new:
            self.rebuild_docs()
        return new

    def mark_lesson(self, lid, status, reason=""):
        if lid.startswith(("C-", "F-")) and not self.lessons.get(lid):
            text = self._resolve_text(lid)
            if not text:
                return None
            self.lessons.apply(ref=lid, status=status, kind="operator", reason=reason,
                               override_text=text)
            return self.lessons.get(lid)
        return self.lessons.set_status(lid, status, reason)

    def forget_lesson(self, substring):
        n = self.lessons.forget(substring)
        if n:
            self.rebuild_docs()
        return n

    # ---- legacy name/type lookup layer ----
    def lookup(self, name):
        if not self.lk:
            return None
        i = self.lk["by_name"].get(name)
        if i is None:
            i = self.lk["by_key"].get(normalize_key(name))
        return self.lk["records"][i] if i is not None else None

    def lookup_key(self, key):
        if not self.lk:
            return None
        i = self.lk["by_key"].get(key)
        return self.lk["records"][i] if i is not None else None

    def get_type(self, typ):
        if not self.lk:
            return []
        return [self.lk["records"][i] for i in self.lk["by_type"].get(typ, [])]

    def suggest(self, substr, limit=15):
        if not self.lk:
            return []
        s, out = substr.lower(), []
        for r in self.lk["records"]:
            if s in r["name"].lower():
                out.append(r)
                if len(out) >= limit:
                    break
        return out

    # ---- operator feedback ----
    def ingest_feedback(self, text, tag="feedback", rebuild=True):
        rec = {"text": text.strip(), "tag": tag}
        with self.paths.feedback.open("a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
        if rebuild:
            self.rebuild_docs()
        return rec


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="CMO CommandLua RAG for the LLM bridge (stdlib only)")
    ap.add_argument("--build", action="store_true", help="build every index")
    ap.add_argument("--audit", action="store_true",
                    help="prove the knowledge base is complete and indexed")
    ap.add_argument("--ask", help="answer one BRIDGE_QUERY line exactly as the bridge would, "
                                  "e.g. \"API ScenEdit_SetUnit\" or \"DB F-16 country=Israel\"")
    ap.add_argument("--query", help="retrieve docs/recipes/lessons for a task")
    ap.add_argument("--context", help="print the full grounding block for a task")
    ap.add_argument("--lesson", help="add a lesson by hand")
    ap.add_argument("--status", help="status for --lesson / filter for --lessons: "
                                     "verified, hypothesis, disproven")
    ap.add_argument("--harvest", help="path to a Lua or console file to harvest lessons from")
    ap.add_argument("--output", help="console output file to pair with --harvest (evidence)")
    ap.add_argument("--forget", help="delete lessons containing this text")
    ap.add_argument("--lessons", action="store_true", help="list stored lessons")
    ap.add_argument("--verify", help="mark a lesson id verified")
    ap.add_argument("--disprove", help="mark a lesson id disproven")
    ap.add_argument("--hypothesis", help="return a lesson id to untested")
    ap.add_argument("--reason", default="", help="evidence for --disprove / --verify")
    ap.add_argument("--platform", help="find v515 entries by name (partial match)")
    ap.add_argument("--ptype", help="narrow --platform by type")
    ap.add_argument("--country", help="narrow --platform by operator country")
    ap.add_argument("--validate", help="path to a Lua build file; validate its unit rows")
    ap.add_argument("--lookup", help="exact/normalized name lookup (legacy layer)")
    ap.add_argument("--suggest", help="substring search (legacy layer)")
    ap.add_argument("--type", help="list records of a type (legacy layer)")
    ap.add_argument("--feedback", help="add an operator note (counts as verified)")
    ap.add_argument("--tag", default="feedback", help="tag for --feedback / --lesson")
    ap.add_argument("-k", type=int, default=6)
    args = ap.parse_args()

    if args.build:
        out = build_all()
        d, l, a, b = out["doc"], out["lookup"], out["api"], out["db515"]
        print("doc_index: {} docs / {} terms".format(d["meta"]["docs"], d["meta"]["terms"]))
        print("lookup_index: {} records".format(l["count"]))
        print("api_index: {} symbols, {} examples".format(a["meta"]["symbols"], a["meta"]["examples"]))
        if b:
            m = b["meta"]
            print("db515_index: {} platforms, {} aircraft with loadouts, {} loadouts, "
                  "{} weapon rows, names from {}, unresolved {}".format(
                      m["platforms"], m["aircraft_with_loadouts"], m["loadouts"],
                      m["weapon_rows"], m["enum_source"], m["unresolved"] or "none"))
        return

    rag = CmoRag()
    if args.audit:
        ok, lines = rag.audit()
        print("\n".join(lines))
        print("KNOWLEDGE BASE COMPLETE" if ok else "KNOWLEDGE BASE INCOMPLETE")
        return
    if args.ask:
        text, _meta = rag.answer_queries(parse_queries("BRIDGE_QUERY: " + args.ask))
        print(text)
        return
    if args.lesson:
        st = (args.status or "hypothesis").lower()
        print("new lesson" if rag.ingest_lesson(args.lesson, tag=args.tag, rebuild=True,
                                                status=st, kind="cli") else "already known")
        return
    for flag, st in (("verify", "verified"), ("disprove", "disproven"), ("hypothesis", "hypothesis")):
        lid = getattr(args, flag)
        if lid:
            rec = rag.mark_lesson(lid, st, args.reason)
            print("{} -> {}".format(lid, rec["status"]) if rec else "no lesson {}".format(lid))
            return
    if args.forget:
        print("forgot {} lesson(s)".format(rag.forget_lesson(args.forget)))
        return
    if args.lessons:
        st = (args.status or "").lower() or None
        recs = rag.lessons.all(status=st)
        print("{} lesson(s){}".format(len(recs), " with status " + st if st else ""))
        for r in recs:
            print("{} {:10s} [{}] {}".format(r["id"], r["status"], r.get("tag", ""),
                                             r.get("text", "")[:100]))
        return
    if args.harvest:
        code = Path(args.harvest).read_text(encoding="utf-8", errors="replace")
        out = Path(args.output).read_text(encoding="utf-8", errors="replace") if args.output else ""
        f = rag.harvest_findings(code, out)
        acts, _log = rag.ingest_findings(f)
        print("harvested {} finding(s): {}".format(len(f), dict(acts)))
        return
    if args.platform:
        rows, info = rag.dbx.search(args.platform, ptype=args.ptype, country=args.country)
        print("{} match(es) [{}]".format(len(rows), info["match"]))
        for r in rows[:60]:
            print(" ", rag.dbx.fmt(r))
        return
    if args.validate:
        code = Path(args.validate).read_text(encoding="utf-8", errors="replace")
        w = rag.validate_lua_units(code)
        print("{} warning(s)".format(len(w)))
        for x in w:
            print("  ", x)
        return
    if args.feedback:
        print("ingested:", rag.ingest_feedback(args.feedback, tag=args.tag))
        return
    if args.context:
        print(rag.retrieve_context(args.context))
        return
    if args.query:
        for d in rag.query(args.query, k=args.k):
            extra = " " + rag.lesson_label(d) if d["kind"] in ("lesson", "feedback") else ""
            print("[{:.3f}] {:8s} {:16s} {}{}".format(d["score"], d["kind"], d["tag"][:16],
                                                      d["title"][:70], extra))
        return
    if args.lookup:
        print(json.dumps(rag.lookup(args.lookup), indent=2))
        return
    if args.suggest:
        for r in rag.suggest(args.suggest):
            print("{:10s} {:>12s}  {}".format(r["type"], r["cost"], r["name"]))
        return
    if args.type:
        rows = rag.get_type(args.type)
        print("{} records of type {}".format(len(rows), args.type))
        for r in rows[:20]:
            print("  ", r["name"])
        return
    ap.print_help()


if __name__ == "__main__":
    main()
