"""
cmo_rag_db.py  -  DB3000 v515 platform catalog for the bridge
============================================================
Stdlib only. Built from knowledge_pack/db515/:

    cmo_platform_lookup_corrected.csv     every platform, type-namespaced
    cmo_aircraft_loadouts.csv             aircraft -> loadout, full detail
    cmo_aircraft_loadout_weapon_totals.csv  optional; weapons per loadout
    cmo_enum_operatorcountry.csv          optional; full country names
    cmo_enum_operatorservice.csv          optional; full service names

The optional files are written by cmo_db515_stage4_scanner.py. Without the
enum files, country and service codes are resolved from the aircraft loadout
table, which leaves a few ship and facility codes numeric; those print as
"code NNNN".

Searches support exact, partial (token prefix) and fuzzy names, filtered by
type, operator country, service, commissioning (introduction) year and
in-service year. DBIDs are namespaced per type, so a reverse lookup of a bare
DBID returns one row per type. Loadout inventories are returned complete,
never truncated.
"""

import csv
import difflib
import io
import json
import os
import re
import zipfile
from collections import Counter
from contextlib import contextmanager
from pathlib import Path

# The large catalog tables stay compressed in this archive (data/README.md).
# A file in the catalog folder wins over its copy in the archive, so a
# rescan with the scanner's --update-bridge replaces the archive data.
ARCHIVE_NAME = "CMO_DB515_FINAL_LOOKUP_LIBRARY.zip"
ARCHIVE_DIR = "CMO_DB515_FINAL_LOOKUP_LIBRARY/"


def default_archive(db_dir):
    """data/<archive> under the package root (db_dir is knowledge_pack/db515)."""
    return Path(db_dir).resolve().parent.parent / "data" / ARCHIVE_NAME


def archive_has(archive, name):
    try:
        if archive and Path(archive).exists():
            with zipfile.ZipFile(str(archive)) as z:
                return (ARCHIVE_DIR + name) in z.namelist()
    except Exception:
        pass
    return False


@contextmanager
def open_catalog(db_dir, name, archive=None):
    """Open a catalog table as text: the local file, else its archive copy.
    Yields None when neither exists."""
    local = Path(db_dir) / name
    if local.exists():
        with local.open(encoding="utf-8-sig", errors="replace", newline="") as f:
            yield f
        return
    archive = archive or default_archive(db_dir)
    if archive_has(archive, name):
        with zipfile.ZipFile(str(archive)) as z:
            with z.open(ARCHIVE_DIR + name) as raw:
                with io.TextIOWrapper(raw, encoding="utf-8-sig", errors="replace", newline="") as f:
                    yield f
        return
    yield None


def catalog_has(db_dir, name, archive=None):
    return (Path(db_dir) / name).exists() or archive_has(archive or default_archive(db_dir), name)

TYPES = ("Aircraft", "Ship", "Submarine", "Facility", "GroundUnit", "Satellite", "Weapon")
TYPE_ALIASES = {"air": "Aircraft", "aircraft": "Aircraft", "plane": "Aircraft",
                "ship": "Ship", "surface": "Ship", "sub": "Submarine",
                "submarine": "Submarine", "facility": "Facility", "land": "Facility",
                "ground": "GroundUnit", "groundunit": "GroundUnit", "unit": "GroundUnit",
                "satellite": "Satellite", "sat": "Satellite"}
COUNTRY_ALIASES = {
    "us": "united states", "usa": "united states", "u s": "united states",
    "united states of america": "united states", "america": "united states",
    "uk": "united kingdom", "britain": "united kingdom", "great britain": "united kingdom",
    "england": "united kingdom", "ussr": "soviet union", "soviet": "soviet union",
    "prc": "china", "roc": "taiwan", "rok": "south korea", "dprk": "north korea",
    "emirates": "uae", "united arab emirates": "uae", "east germany": "germany ddr",
    "gdr": "germany ddr", "ddr": "germany ddr", "west germany": "germany frg",
    "frg": "germany frg", "drc": "drc zaire", "zaire": "drc zaire",
}
GENERIC_OPERATORS = ("", "generic", "commercial", "civilian", "n/a", "none", "unknown")
NEUTRAL_SIDE_WORDS = ("civil", "merchant", "commercial", "neutral", "airline", "traffic",
                      "fishing", "shipping")

_TOK = re.compile(r"[a-z0-9]+")


def normalize_key(text):
    out = re.sub(r"[^0-9a-z]+", "_", str(text or "").lower())
    return re.sub(r"_+", "_", out).strip("_")


def toks(text):
    return _TOK.findall(str(text or "").lower())


def _int(v, default=0):
    try:
        return int(float(str(v).strip()))
    except (TypeError, ValueError):
        return default


def _flag(v):
    return str(v or "0").strip() not in ("0", "", "0.0", "False", "false", "None")


def parse_year_expr(expr):
    """'1990' -> (1990, 1990); '1985-1995' -> (1985, 1995); '<=1990' ->
    (None, 1990); '>2000' -> (2001, None). Returns (lo, hi) or None."""
    e = str(expr or "").strip().replace(" ", "")
    if not e:
        return None
    m = re.fullmatch(r"(\d{4})-(\d{4})", e)
    if m:
        a, b = int(m.group(1)), int(m.group(2))
        return (min(a, b), max(a, b))
    m = re.fullmatch(r"(<=|>=|<|>|=)?(\d{4})", e)
    if not m:
        return None
    op, y = m.group(1) or "=", int(m.group(2))
    return {"=": (y, y), "<=": (None, y), ">=": (y, None),
            "<": (None, y - 1), ">": (y + 1, None)}[op]


def match_country(query, value):
    """Token match: every query token must equal a token of the operator name,
    so 'niger' does not match 'Nigeria' and 'korea' matches both Koreas."""
    q = " ".join(toks(query))
    q = COUNTRY_ALIASES.get(q, q)
    qt = q.split()
    vt = toks(value)
    if not qt:
        return True
    return all(t in vt for t in qt)


def match_service(query, value):
    qt, vt = toks(query), toks(value)
    return all(t in vt for t in qt) if qt else True


class PlatformDB:
    def __init__(self, db_dir, index_path, loadout_path, weapons_path, autobuild=True):
        self.dir = Path(db_dir)
        self.index_path = Path(index_path)
        self.loadout_path = Path(loadout_path)
        self.weapons_path = Path(weapons_path)
        self.idx = None
        self._loadouts = None
        self._weapons = None
        self._owners = None
        self._names = None
        if self.index_path.exists():
            try:
                self.idx = json.loads(self.index_path.read_text(encoding="utf-8"))
                if self.idx.get("meta", {}).get("schema", 1) < 2:
                    self.idx = None          # pre-status index: rebuild
            except Exception:
                self.idx = None
        if self.idx is None and autobuild and catalog_has(self.dir, "cmo_platform_lookup_corrected.csv"):
            try:
                self.build()
            except Exception:
                self.idx = None

    @property
    def version(self):
        """The database the catalog was extracted from, e.g. DB3K_519.
        Written by the scanner as cmo_db_version.txt; the shipped files are
        DB3K_515."""
        f = self.dir / "cmo_db_version.txt"
        try:
            v = f.read_text(encoding="utf-8").strip() if f.exists() else ""
        except Exception:
            v = ""
        return v or "DB3K_515"

    @property
    def label(self):
        m = re.search(r"_(\d+)\s*$", self.version) or re.search(r"(\d{3,})", self.version)
        return "DB3000 v{}".format(m.group(1)) if m else self.version

    @property
    def ok(self):
        return bool(self.idx)

    # -- build ---------------------------------------------------------------
    def _enum(self, name):
        out = {}
        with open_catalog(self.dir, name) as f:
            if f is not None:
                for r in csv.DictReader(f):
                    k = str(r.get("ID") or r.get("id") or "").strip()
                    v = (r.get("Description") or r.get("description") or "").strip()
                    if k and v:
                        out[k] = v
        return out

    def build(self):
        plat_csv = self.dir / "cmo_platform_lookup_corrected.csv"
        lo_csv = self.dir / "cmo_aircraft_loadouts.csv"
        wt_csv = self.dir / "cmo_aircraft_loadout_weapon_totals.csv"
        code_country = self._enum("cmo_enum_operatorcountry.csv")
        code_service = self._enum("cmo_enum_operatorservice.csv")
        enum_source = "enum tables" if code_country else "aircraft loadout table"

        pairs = {}            # aircraft dbid -> [loadout ids]
        loadouts = {}         # loadout id -> detail (shared across airframes)
        strings = {}          # interned long strings (mission profiles)

        def intern(s):
            s = (s or "").strip()
            if s not in strings:
                strings[s] = len(strings)
            return strings[s]

        with open_catalog(self.dir, lo_csv.name) as f:
            if f is not None:
                for r in csv.DictReader(f):
                    ac, lo = _int(r.get("aircraft_dbid"), None), _int(r.get("loadout_dbid"), None)
                    if ac is None or lo is None:
                        continue
                    pairs.setdefault(str(ac), []).append(lo)
                    if str(lo) not in loadouts:
                        loadouts[str(lo)] = {
                            "n": r.get("loadout_name") or "",
                            "r": r.get("role") or "",
                            "t": r.get("time_of_day") or "",
                            "w": r.get("weather") or "",
                            "p": intern(r.get("mission_profile")),
                            "cr": _int(r.get("loadout_defaultcombatradius")),
                            "ts": _int(r.get("loadout_defaulttimeonstation")),
                            "q": _flag(r.get("loadout_quickturnaround")),
                            "b": _flag(r.get("loadout_requiresbuddyillumination")),
                            "h": _flag(r.get("loadout_hypothetical")),
                            "d": _flag(r.get("loadout_deprecated")),
                            "pm": r.get("loadout_payloadweightdragmodifier") or "",
                        }
                    cc, cs = r.get("aircraft_operatorcountry"), r.get("aircraft_operatorservice")
                    if cc and r.get("operator_country") and cc not in code_country:
                        code_country[cc] = r["operator_country"]
                    if cs and r.get("operator_service") and cs not in code_service:
                        code_service[cs] = r["operator_service"]

        plats, by_name = {}, {}
        with open_catalog(self.dir, plat_csv.name) as f:
            for r in csv.DictReader(f):
                t = (r.get("platform_type") or "").strip()
                d = _int(r.get("dbid"), None)
                if not t or d is None:
                    continue
                cc = (r.get("operatorcountry") or "").strip()
                cs = (r.get("operatorservice") or "").strip()
                rec = {
                    "type": t, "dbid": d, "name": r.get("name", ""),
                    "country": code_country.get(cc, ("code " + cc) if cc else ""),
                    "service": code_service.get(cs, ("code " + cs) if cs else ""),
                    "year": _int(r.get("yearcommissioned")),
                    "year_end": _int(r.get("yeardecommissioned")),
                    "hypothetical": _flag(r.get("hypothetical")),
                    "deprecated": _flag(r.get("deprecated")),
                }
                key = "{}:{}".format(t, d)
                plats[key] = rec
                by_name.setdefault(normalize_key(rec["name"]), []).append(key)

        # weapons belong to the loadout (DataLoadoutWeapons.ID -> DataLoadout.ID),
        # so the rows of the first airframe seen for a loadout are its list;
        # the same loadout on other airframes repeats them
        weapons, owner = {}, {}
        with open_catalog(self.dir, wt_csv.name) as f:
            if f is not None:
                for r in csv.DictReader(f):
                    lo = str(_int(r.get("loadout_dbid"), ""))
                    ac = r.get("aircraft_dbid")
                    if not lo:
                        continue
                    if owner.setdefault(lo, ac) != ac:
                        continue
                    weapons.setdefault(lo, []).append(
                        [_int(r.get("weapon_dbid")), r.get("weapon_name") or "",
                         _int(r.get("default_quantity")), _int(r.get("max_quantity")),
                         _flag(r.get("optional")), _flag(r.get("internal"))])

        unresolved = Counter()
        for rec in plats.values():
            if rec["country"].startswith("code "):
                unresolved["country"] += 1
            if rec["service"].startswith("code "):
                unresolved["service"] += 1

        self.idx = {
            "meta": {"schema": 2, "db": self.version, "platforms": len(plats), "aircraft_with_loadouts": len(pairs),
                     "loadouts": len(loadouts), "weapon_rows": sum(len(v) for v in weapons.values()),
                     "enum_source": enum_source, "unresolved": dict(unresolved)},
            "platforms": plats, "by_name": by_name, "pairs": pairs,
        }
        self._write(self.index_path, self.idx)
        self._write(self.loadout_path, {"profiles": sorted(strings, key=strings.get),
                                        "loadouts": loadouts})
        if weapons:
            self._write(self.weapons_path, weapons)
        elif self.weapons_path.exists():
            self.weapons_path.unlink()
        self._loadouts = self._weapons = self._owners = self._names = None
        return self.idx

    @staticmethod
    def _write(path, data):
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_name(path.name + ".tmp")
        tmp.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        os.replace(str(tmp), str(path))

    # -- lazy parts ----------------------------------------------------------------
    def _lo(self):
        if self._loadouts is None:
            self._loadouts = {"profiles": [], "loadouts": {}}
            if self.loadout_path.exists():
                try:
                    self._loadouts = json.loads(self.loadout_path.read_text(encoding="utf-8"))
                except Exception:
                    pass
        return self._loadouts

    def _wt(self):
        if self._weapons is None:
            self._weapons = {}
            if self.weapons_path.exists():
                try:
                    self._weapons = json.loads(self.weapons_path.read_text(encoding="utf-8"))
                except Exception:
                    pass
        return self._weapons

    def owners(self, loadout_id):
        if self._owners is None:
            self._owners = {}
            for ac, los in (self.idx or {}).get("pairs", {}).items():
                for lo in los:
                    self._owners.setdefault(str(lo), []).append(int(ac))
        return self._owners.get(str(int(loadout_id)), [])

    # -- core reads ------------------------------------------------------------------
    def platform(self, ptype, dbid):
        if not self.idx:
            return None
        return self.idx["platforms"].get("{}:{}".format(self.norm_type(ptype) or ptype, int(dbid)))

    @staticmethod
    def norm_type(ptype):
        if not ptype:
            return None
        p = str(ptype).strip()
        for t in TYPES:
            if p.lower() == t.lower():
                return t
        return TYPE_ALIASES.get(p.lower(), p)

    def by_dbid(self, dbid, ptype=None):
        if not self.idx:
            return []
        t = self.norm_type(ptype)
        types = [t] if t else TYPES
        out = []
        for ty in types:
            r = self.idx["platforms"].get("{}:{}".format(ty, int(dbid)))
            if r:
                out.append(r)
        return out

    def loadout_ids(self, aircraft_dbid):
        if not self.idx:
            return []
        return list(self.idx["pairs"].get(str(int(aircraft_dbid)), []))

    def loadout(self, loadout_id):
        lo = self._lo()
        d = lo["loadouts"].get(str(int(loadout_id)))
        if not d:
            return None
        out = dict(d)
        out["id"] = int(loadout_id)
        try:
            out["profile"] = lo["profiles"][d["p"]]
        except Exception:
            out["profile"] = ""
        out["weapons"] = self._wt().get(str(int(loadout_id)), [])
        return out

    def loadouts(self, aircraft_dbid):
        """Every loadout the airframe can carry, complete."""
        out = []
        for lo in self.loadout_ids(aircraft_dbid):
            d = self.loadout(lo)
            if d:
                out.append(d)
        return out

    def loadout_names(self, aircraft_dbid):
        return {str(d["id"]): d["n"] for d in self.loadouts(aircraft_dbid)}

    def validate_pairing(self, aircraft_dbid, loadout_id):
        return int(loadout_id) in self.loadout_ids(aircraft_dbid)

    # -- search ------------------------------------------------------------------------
    def _name_pool(self):
        if self._names is None:
            self._names = sorted(self.idx["by_name"].keys()) if self.idx else []
        return self._names

    def search(self, name="", match="auto", ptype=None, country=None, service=None,
               year=None, active=None, include_hypothetical=True,
               include_deprecated=True):
        """Return (rows, info). rows are sorted best first; info explains how
        they were found and what the filters excluded. Never truncated here:
        the caller pages."""
        info = {"match": "", "excluded_unknown_year": 0, "filters": []}
        if not self.idx:
            return [], info
        plats = self.idx["platforms"]
        q = (name or "").strip()
        nk = normalize_key(q)
        qt = toks(q)
        cand = {}                                  # key -> score (lower is better)

        def add(keys, score):
            for k in keys:
                if k not in cand or cand[k] > score:
                    cand[k] = score

        modes = [match] if match in ("exact", "partial", "fuzzy") else \
            ["exact", "partial", "relaxed", "fuzzy"]
        if not q:
            add(plats.keys(), 5)
            info["match"] = "filters only"
        else:
            for mode in modes:
                if mode == "exact":
                    add(self.idx["by_name"].get(nk, []), 0)
                    if not cand:
                        low = q.lower()
                        add([k for k, r in plats.items() if r["name"].lower() == low], 0)
                elif mode == "partial":
                    for k, r in plats.items():
                        nt = toks(r["name"])
                        if qt and all(any(w.startswith(t) for w in nt) for t in qt):
                            starts = r["name"].lower().startswith(q.lower())
                            add([k], 1 if starts else 2 + (len(nt) - len(qt)) * 0.01)
                    if not cand and len(q) >= 3:
                        low = q.lower()
                        add([k for k, r in plats.items() if low in r["name"].lower()], 3)
                elif mode == "relaxed" and len(qt) >= 3:
                    # most query words present: 'F-16C Fighting Falcon' finds
                    # 'F-16C Blk 30 Falcon' before any fuzzy guess
                    need = max(2, int(len(qt) * 0.6 + 0.999))
                    for k, r in plats.items():
                        nt = toks(r["name"])
                        hit = sum(1 for t in qt if any(w.startswith(t) for w in nt))
                        if hit >= need and qt[0] in nt:
                            add([k], 3 + (len(qt) - hit) * 0.1 + len(nt) * 0.001)
                elif mode == "fuzzy":
                    close = difflib.get_close_matches(nk, self._name_pool(), n=40, cutoff=0.55)
                    for i, c in enumerate(close):
                        add(self.idx["by_name"].get(c, []), 4 + i * 0.01)
                if cand:
                    info["match"] = mode
                    if match == "auto":
                        break
        t = self.norm_type(ptype)
        rows = []
        yr = parse_year_expr(year) if year else None
        act = _int(active, None) if active else None
        for k, sc in cand.items():
            r = plats[k]
            if t and r["type"] != t:
                continue
            if country and not match_country(country, r["country"]):
                continue
            if service and not match_service(service, r["service"]):
                continue
            if not include_hypothetical and r["hypothetical"]:
                continue
            if not include_deprecated and r["deprecated"]:
                continue
            if yr:
                if not r["year"]:
                    info["excluded_unknown_year"] += 1
                    continue
                lo, hi = yr
                if (lo and r["year"] < lo) or (hi and r["year"] > hi):
                    continue
            if act:
                if not r["year"]:
                    info["excluded_unknown_year"] += 1
                    continue
                if r["year"] > act or (r["year_end"] and r["year_end"] < act):
                    continue
            rows.append((sc, r))
        if country and not rows and cand:
            # a country written differently (no token hit): try a substring
            low = country.lower()
            for k, sc in cand.items():
                r = plats[k]
                if low in r["country"].lower() and (not t or r["type"] == t):
                    rows.append((sc + 0.5, r))
            if rows:
                info["filters"].append("country matched by substring")
        rows.sort(key=lambda x: (round(x[0], 3), x[1]["hypothetical"], x[1]["deprecated"],
                                 x[1]["name"].lower(), x[1]["type"], x[1]["year"], x[1]["dbid"]))
        for f, v in (("type", t), ("country", country), ("service", service),
                     ("year", year), ("active", active)):
            if v:
                info["filters"].append("{}={}".format(f, v))
        if not include_hypothetical:
            info["filters"].append("hypothetical excluded")
        if not include_deprecated:
            info["filters"].append("deprecated excluded")
        return [r for _s, r in rows], info

    def find(self, name, ptype=None, country=None):
        """Exact-name records, narrowed by type and country (the old API)."""
        rows, _ = self.search(name, match="exact", ptype=ptype, country=country)
        return rows

    def suggest(self, substr, limit=15):
        rows, _ = self.search(substr, match="partial")
        return rows[:limit]

    def countries(self, needle=""):
        c = Counter(r["country"] for r in (self.idx or {}).get("platforms", {}).values())
        n = (needle or "").lower()
        return sorted((k, v) for k, v in c.items() if not n or n in k.lower())

    def services(self, needle=""):
        c = Counter(r["service"] for r in (self.idx or {}).get("platforms", {}).values())
        n = (needle or "").lower()
        return sorted((k, v) for k, v in c.items() if not n or n in k.lower())

    # -- formatting -------------------------------------------------------------------
    @staticmethod
    def fmt(r):
        yrs = "{}-{}".format(r["year"] or "?", r["year_end"] or "") if r.get("year_end") \
            else "{}".format(r["year"] or "year unknown")
        flags = "".join((" HYPOTHETICAL" if r["hypothetical"] else "",
                         " DEPRECATED" if r["deprecated"] else ""))
        return "{}:{} | {} | {} / {} | {}{}".format(
            r["type"], r["dbid"], r["name"], r["country"] or "-", r["service"] or "-", yrs, flags)

    def fmt_loadouts(self, aircraft_dbid, role=None):
        """The complete loadout inventory as text lines. Nothing is clipped;
        mission profiles are listed once and referenced as P1, P2, ..."""
        los = self.loadouts(aircraft_dbid)
        if role:
            los = [d for d in los if role.lower() in (d["r"] or "").lower()]
        prof, lines = {}, []
        for d in los:
            if d["profile"] and d["profile"] not in prof:
                prof[d["profile"]] = "P{}".format(len(prof) + 1)
        for d in los:
            flags = "".join((" QTA" if d["q"] else "", " BUDDY-ILLUM" if d["b"] else "",
                             " HYPOTHETICAL" if d["h"] else "", " DEPRECATED" if d["d"] else ""))
            unarmed = " UNARMED" if d["id"] in (3, 4) else ""
            line = ("{id} | {n} | role={r} | {t} | {w} | combat_radius={cr} | "
                    "time_on_station={ts} | profile={p}{f}{u}").format(
                id=d["id"], n=d["n"], r=d["r"] or "-", t=d["t"] or "-", w=d["w"] or "-",
                cr=d["cr"], ts=d["ts"], p=prof.get(d["profile"], "-"), f=flags, u=unarmed)
            if d.get("weapons"):
                ws = []
                for wid, wn, dq, mq, opt, internal in d["weapons"]:
                    ws.append("{} x{}{} [w{}]{}{}".format(
                        wn, dq, "/{}".format(mq) if mq and mq != dq else "", wid,
                        " optional" if opt else "", " internal" if internal else ""))
                line += "\n      weapons: " + "; ".join(ws)
            lines.append(line)
        legend = ["{} = {}".format(v, k) for k, v in prof.items()]
        return lines, legend
