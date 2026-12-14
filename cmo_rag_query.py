"""
cmo_rag_query.py  -  on-demand library queries and stall-aware retrieval
=======================================================================
Stdlib only.

1. QUERY LINES. The LLM asks the local library for exactly what it needs,
   inside its Lua code block, one query per line:

       -- BRIDGE_QUERY: API ScenEdit_SetUnit
       -- BRIDGE_QUERY: DB F-16 type=Aircraft country=Israel active=2016
       print("BRIDGE_QUERY: LOADOUTS 5456")

   A reply that holds nothing but query lines is answered at once with no
   CMO run (no console turn, no 30 second recreational-console wait). A reply
   that holds queries and code runs the code; the answers ride along with
   the next prompt. BRIDGE_LOOKUP: <name> type=X is still accepted and is
   treated as a DB query.

2. RETRIEVAL PLANNER. Tracks what each cycle was given and how it ended.
   After repeated failures it raises the retrieval level so the next prompt
   is different, not a copy of the one that already failed:

       0 NORMAL    task-driven retrieval; skips what was sent recently
       1 REFINE    focus on the failing symbols: exact API reference,
                   parameter tables, validated calls; drop everything the
                   failing streak already received
       2 BROADEN   add the failing symbols' family and alternative recipes,
                   known-false lessons, more reference notes
       3 WIDE      also list the call shapes that already failed and tell
                   the LLM to change approach or halt
"""

import re

KINDS = {"API", "SIG", "PROPS", "PARAMS", "ENUM", "EXAMPLES", "RECIPE", "SEARCH",
         "LESSONS", "SYMBOLS", "DB", "DBID", "LOADOUTS", "LOADOUT", "COUNTRIES",
         "SERVICES", "HELP"}
KIND_ALIASES = {"SIGNATURE": "SIG", "WRAPPER": "PROPS", "PROPERTIES": "PROPS",
                "FIELDS": "PROPS", "SELECTOR": "PARAMS", "PARAMETERS": "PARAMS",
                "TYPE": "ENUM", "VALUES": "ENUM", "EXAMPLE": "EXAMPLES",
                "RECIPES": "RECIPE", "FIND": "SEARCH", "DOC": "SEARCH", "DOCS": "SEARCH",
                "LESSON": "LESSONS", "SYMBOL": "SYMBOLS", "LIST": "SYMBOLS",
                "PLATFORM": "DB", "LOOKUP": "DB", "REVERSE": "DBID",
                "INVENTORY": "LOADOUTS", "COUNTRY": "COUNTRIES", "SERVICE": "SERVICES"}
FLAG_WORDS = {"full", "all", "again"}

_QLINE = re.compile(r"BRIDGE_(QUERY|LOOKUP)\s*:\s*(.*)$", re.IGNORECASE)
_OPT = re.compile(r"\b([A-Za-z_]+)\s*(<=|>=|=|<|>)\s*(\"[^\"]*\"|'[^']*'|[^\s,;]+)")

QUERY_HELP = """\
BRIDGE_QUERY syntax (one per line, in a Lua comment or a print):
  API <symbol>[, <symbol>] [full]   exact reference: signature, parameter table,
                                    returns, notes, validated calls, lessons
  SIG <symbol>                      one-line signature
  PROPS <wrapper>                   wrapper properties and methods (Unit, Side, ...)
  PARAMS <selector or symbol>       parameter table fields (UnitSelector, NewUnit, ...)
  ENUM <type>                       accepted values (Altitude, WCS, Awareness, ...)
  EXAMPLES <symbol>                 every example that calls it, validated first
  RECIPE <topic>                    working recipes for a task
  SEARCH <text>                     free search over the whole library
  LESSONS <topic> [status=verified|hypothesis|disproven|all]
  SYMBOLS <prefix or category>      list known symbols (ScenEdit_Set, Missions, ...)
  DB <name> [type=] [country=] [service=] [year=1990|1985-1995|<=1990]
            [active=2016] [match=exact|partial|fuzzy] [hyp=0] [dep=0] [page=2]
  DBID <dbid> [type=]  or  DBID Aircraft:5456      reverse lookup
  LOADOUTS <aircraft dbid> [role=<text>]           complete loadout inventory
  LOADOUT <loadout dbid>                           one loadout and its airframes
  COUNTRIES [text]   SERVICES [text]               operator names as the DB spells them
A reply holding only query lines costs no CMO run."""


def _query_body(line, m):
    """The query text of a matched line. For a print form, stop at the quote
    that closes the string literal; a comment or bare form runs to the end."""
    body = m.group(2)
    j = m.start() - 1
    while j >= 0 and line[j] in " \t":
        j -= 1
    if j >= 0 and line[j] in "\"'":
        q, k = line[j], 0
        while k < len(body):
            if body[k] == "\\":
                k += 2
                continue
            if body[k] == q:
                break
            k += 1
        body = body[:k].replace("\\" + q, q)
    return body.strip().rstrip(";").strip()


def _is_dynamic(line):
    return ".." in line.split("BRIDGE_", 1)[-1]


def parse_queries(text):
    """Return a list of {kind, args, opts, flags, raw, key} in order, deduped."""
    out, seen = [], set()
    for line in (text or "").splitlines():
        m = _QLINE.search(line)
        if not m:
            continue
        if _is_dynamic(line) and "print" in line[:m.start()]:
            continue                      # answered when it prints at runtime
        body = _query_body(line, m)
        if not body:
            continue
        if m.group(1).upper() == "LOOKUP":
            kind, args = "DB", body
        else:
            head, _, args = body.partition(" ")
            kind = KIND_ALIASES.get(head.upper(), head.upper())
            if kind not in KINDS:
                kind, args = "SEARCH", body
        opts = {}
        for om in _OPT.finditer(args):
            k = om.group(1).lower()
            op, v = om.group(2), om.group(3).strip("\"'")
            opts[k] = v if op == "=" else op + v
        rest = _OPT.sub(" ", args)
        words = rest.split()
        flags = {w.lower() for w in words if w.lower() in FLAG_WORDS}
        rest = " ".join(w for w in words if w.lower() not in FLAG_WORDS).strip(" ,;")
        key = "{} {} {}".format(kind, rest.lower(), sorted(opts.items()))
        if key in seen:
            continue
        seen.add(key)
        out.append({"kind": kind, "args": rest, "opts": opts, "flags": flags,
                    "raw": body, "key": key})
    return out


def strip_query_lines(code):
    """Remove static query lines (they are answered before the run) and the
    query part of any comment. Dynamic print forms are kept so they print at
    runtime and get answered then."""
    out = []
    for line in (code or "").split("\n"):
        m = _QLINE.search(line)
        if not m:
            out.append(line)
            continue
        cpos = line.find("--")
        if 0 <= cpos < m.start():
            kept = line[:cpos].rstrip()
            if kept:
                out.append(kept)
            continue
        if _is_dynamic(line):
            out.append(line)
            continue
        stripped = line.strip()
        if re.match(r"^print\s*\(.*\)\s*;?$", stripped) or stripped.upper().startswith("BRIDGE_"):
            continue
        out.append(line)
    return "\n".join(out)


def has_executable_lua(code):
    """True when anything other than comments, code fences and blank space
    remains."""
    c = re.sub(r"(?m)^\s*```[A-Za-z]*\s*$", "", code or "")
    c = re.sub(r"--\[(=*)\[.*?\]\1\]", "", c, flags=re.DOTALL)
    c = re.sub(r"--[^\n]*", "", c)
    return bool(c.strip())


# ----------------------------------------------------------------------
# error analysis
# ----------------------------------------------------------------------
API_PATTERN = re.compile(
    r"\b(?:ScenEdit_[A-Za-z0-9_]+|VP_[A-Za-z0-9_]+|Tool_[A-Za-z0-9_]+|"
    r"UI_[A-Za-z0-9_]+|World_[A-Za-z0-9_]+|Command_[A-Za-z0-9_]+|"
    r"Exporter_[A-Za-z0-9_]+|GetScenarioTitle|SetScenarioTitle|GetBuildNumber)\b")
_ERRLINE = re.compile(r"(CMO_ERROR|ERROR|attempt to|bad argument|unknown CMO symbols|"
                      r"not in the local index|nil value|syntax|SIMCTL_ERR|AUDIT_ERR)",
                      re.IGNORECASE)


def error_symbols(output, code=""):
    """Symbols and fields named by the failure, most specific first."""
    syms, fields = [], []

    def add(lst, x):
        if x and x not in lst:
            lst.append(x)

    for line in (output or "").splitlines():
        if not _ERRLINE.search(line):
            continue
        m = re.search(r"FUNCTION=([A-Za-z_][A-Za-z0-9_]*)", line)
        if m and API_PATTERN.match(m.group(1)):
            add(syms, m.group(1))
        for s in API_PATTERN.findall(line):
            add(syms, s)
        for f in re.findall(r"\((?:field|method|global|local|upvalue) '([A-Za-z_]\w*)'\)", line):
            add(fields, f)
        for f in re.findall(r"to '([A-Za-z_]\w*)'", line):
            if API_PATTERN.match(f):
                add(syms, f)
            else:
                add(fields, f)
    return syms, fields


class RetrievalPlanner:
    def __init__(self, stall_after=2, broaden_after=3, wide_after=5,
                 resend_after=6, api_resend_after=3, dedupe=True):
        self.stall_after = max(1, int(stall_after))
        self.broaden_after = max(self.stall_after, int(broaden_after))
        self.wide_after = max(self.broaden_after, int(wide_after))
        self.resend_after = int(resend_after)
        self.api_resend_after = int(api_resend_after)
        self.dedupe = bool(dedupe)
        self.reset()

    @classmethod
    def from_cfg(cls, cfg):
        g = (lambda k, d: cfg.get(k, d)) if cfg else (lambda k, d: d)
        return cls(stall_after=g("bridge.rag_stall_after", 2),
                   broaden_after=g("bridge.rag_broaden_after", 3),
                   wide_after=g("bridge.rag_wide_after", 5),
                   resend_after=g("bridge.rag_resend_after_cycles", 6),
                   api_resend_after=g("bridge.rag_api_resend_after_cycles", 3),
                   dedupe=g("bridge.rag_dedupe", True))

    def reset(self):
        self.supplied = {}          # doc id -> {"cycle", "title"}
        self.history = []           # executed cycles, oldest first
        self.queries = {}           # query key -> cycle answered
        self.last_ids = set()

    # -- ledger --------------------------------------------------------
    def note_supplied(self, items, cycle):
        ids = set()
        for i, title in items or []:
            self.supplied[i] = {"cycle": cycle, "title": title}
            ids.add(i)
        self.last_ids = ids

    def supplied_within(self, doc_id, cycle, window):
        """Cycle it was last supplied, if inside the window, else None."""
        if not self.dedupe or cycle is None:
            return None
        rec = self.supplied.get(doc_id)
        if rec and cycle - rec["cycle"] < window:
            return rec["cycle"]
        return None

    def query_seen(self, key, cycle, window=2):
        c = self.queries.get(key)
        return c if (c is not None and cycle is not None and cycle - c < window) else None

    def note_query(self, key, cycle):
        self.queries[key] = cycle

    # -- outcomes --------------------------------------------------------
    def record_outcome(self, cycle, failed, sig="", symbols=(), fields=(), calls=()):
        self.history.append({"cycle": cycle, "failed": bool(failed), "sig": sig or "",
                             "symbols": list(symbols or []), "fields": list(fields or []),
                             "ids": set(self.last_ids), "calls": list(calls or [])})
        self.history = self.history[-40:]

    def streak(self):
        n = 0
        for h in reversed(self.history):
            if not h["failed"]:
                break
            n += 1
        return n

    def same_sig_run(self):
        if not self.history or not self.history[-1]["sig"]:
            return 0
        sig, n = self.history[-1]["sig"], 0
        for h in reversed(self.history):
            if h["sig"] != sig:
                break
            n += 1
        return n

    def plan(self, cycle=None):
        s, r = self.streak(), self.same_sig_run()
        level = 0
        if s >= self.stall_after:
            level = 1
        if s >= self.broaden_after or (r >= self.stall_after + 1 and s >= self.stall_after):
            level = 2
        if s >= self.wide_after:
            level = 3
        similar = False
        if len(self.history) >= 2 and s >= 1:
            a, b = self.history[-1]["ids"], self.history[-2]["ids"]
            if a and b and len(a & b) / float(len(a | b)) >= 0.7:
                similar = True
                level = max(level, 1 if s < self.stall_after else 2)
        streak = self.history[-s:] if s else []
        focus, fields, ids, calls = [], [], set(), []
        for h in reversed(streak):
            for x in h["symbols"]:
                if x not in focus:
                    focus.append(x)
            for x in h["fields"]:
                if x not in fields:
                    fields.append(x)
            ids |= h["ids"]
            for c in h["calls"]:
                if c not in calls:
                    calls.append(c)
        return {"level": level, "streak": s, "same_sig": r, "similar_context": similar,
                "focus_symbols": focus[:5], "focus_fields": fields[:6],
                "exclude_ids": ids if level >= 1 else set(),
                "failed_calls": calls[:8], "last_sig": streak[-1]["sig"] if streak else "",
                "cycle": cycle}

    @staticmethod
    def notice(plan):
        """The STALL NOTICE text for a plan at level 1 or higher."""
        lv = plan.get("level", 0)
        if lv <= 0:
            return ""
        names = {1: "REFINE", 2: "BROADEN", 3: "WIDE"}
        lines = ["### STALL NOTICE (retrieval level {} {})".format(lv, names.get(lv, ""))]
        lines.append("{} failing cycle(s) in a row{}.".format(
            plan.get("streak", 0),
            ", the same fault {} times".format(plan["same_sig"]) if plan.get("same_sig", 0) > 1 else ""))
        if plan.get("similar_context"):
            lines.append("The last two prompts carried nearly the same context; this one "
                         "replaces it with material not sent during the streak.")
        if plan.get("last_sig"):
            lines.append("LAST FAULT: " + plan["last_sig"][:300])
        if plan.get("focus_symbols"):
            lines.append("FAILING SYMBOLS: " + ", ".join(plan["focus_symbols"]))
        if plan.get("focus_fields"):
            lines.append("FIELDS NAMED BY THE ERROR: " + ", ".join(plan["focus_fields"]))
        lines.append("Do not resubmit a variation of the same call. Check the exact reference "
                     "below, or ask with BRIDGE_QUERY (API, PARAMS, PROPS, EXAMPLES) in a "
                     "query-only reply before writing code again.")
        if plan.get("reread"):
            lines.append("ALREADY SENT AND STILL THE BEST MATCH (re-read them above; not resent):")
            lines.extend("  " + r for r in plan["reread"])
        if lv >= 3 and plan.get("failed_calls"):
            lines.append("CALL SHAPES THAT ALREADY FAILED IN THIS STREAK:")
            lines.extend("  " + c[:300] for c in plan["failed_calls"])
            lines.append("Take a different documented route, or print BRIDGE_HALT with what "
                         "you need if no documented route exists.")
        return "\n".join(lines)
