"""
cmo_rag_lessons.py  -  persistent learning with an evidence status
=================================================================
Stdlib only. Every lesson the bridge keeps carries one of three statuses:

    verified     confirmed by runtime evidence on this build (a RAG_VERIFIED
                 line that actually reached the console), curated knowledge
                 from CMO_LUA_SESSION_RAG.md, or an operator note
    hypothesis   a claim nobody has tested yet (RAG_HYPOTHESIS, RAG_NOTE,
                 LESSON, rag_* keystore writes, and any RAG_VERIFIED line
                 that appeared only in code and never printed)
    disproven    a claim a run refuted (RAG_DISPROVEN that reached the
                 console). Kept, never served as fact, shown only as a
                 short KNOWN FALSE warning so the same mistake is not retried

Evidence rule: only lines that reach the console count. A script can carry a
RAG_VERIFIED print inside a branch that never executed; that is a claim, not
a confirmation, so it is stored as a hypothesis.

Every record has a stable id derived from its text:  L-xxxxxxxx (harvested),
C-xxxxxxxx (curated file), F-xxxxxxxx (operator feedback). The LLM can promote
or retract a lesson by id:  RAG_VERIFIED: L-1a2b3c4d  /  RAG_DISPROVEN: L-1a2b3c4d
because <evidence>.

Legacy lessons.jsonl lines (text + tag only) are migrated on first load to
status "hypothesis", source "legacy", with a one-time backup of the old file.
"""

import hashlib
import json
import os
import re
import time
from collections import Counter
from pathlib import Path

STATUSES = ("verified", "hypothesis", "disproven")
RANK = {"disproven": 0, "hypothesis": 1, "verified": 2}

_NORM = re.compile(r"[^0-9a-z]+")
_WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_']*")
_ID = re.compile(r"^\s*\[?([LCF]-[0-9a-f]{8})\]?\b[\s:,-]*(.*)$", re.DOTALL)
_DIRECTIVE = ("RAG_VERIFIED", "RAG_HYPOTHESIS", "RAG_DISPROVEN", "RAG_NOTE", "LESSON")
_KIND_OF = {"RAG_VERIFIED": "verified", "RAG_HYPOTHESIS": "hypothesis",
            "RAG_DISPROVEN": "disproven", "RAG_NOTE": "hypothesis",
            "LESSON": "hypothesis"}

# runtime lines: the directive must start the line (an echoed script line
# starts with ">>" or "print(" and therefore never counts as evidence)
_OUT_LINE = re.compile(
    r"^[ \t]*(RAG_VERIFIED|RAG_HYPOTHESIS|RAG_DISPROVEN|RAG_NOTE|LESSON)[ \t]*:[ \t]*(.+)$",
    re.MULTILINE)
# code form:  print("RAG_VERIFIED: ..." .. x), wherever it sits on the line
_PRINT_OPEN = re.compile(r"\bprint\s*\(")
_DIRECTIVE_IN = re.compile(r"(RAG_VERIFIED|RAG_HYPOTHESIS|RAG_DISPROVEN|RAG_NOTE|LESSON)\s*:",
                           re.IGNORECASE)


def _print_args(code):
    """The argument text of every print(...) call, parentheses balanced and
    strings respected, so 'if ok then print("...") end' is found too."""
    out = []
    for m in _PRINT_OPEN.finditer(code or ""):
        i, depth, n = m.end(), 1, len(code)
        j = i
        while j < n and depth:
            ch = code[j]
            if ch in "\"'":
                q = ch
                j += 1
                while j < n and code[j] != q and code[j] != "\n":
                    j += 2 if code[j] == "\\" else 1
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
            j += 1
        if depth == 0:
            out.append(code[i:j - 1])
    return out
# keystore form used throughout the Hormuz playtests, direct or pcall:
#   ScenEdit_SetKeyValue("rag_x", "...")   pcall(ScenEdit_SetKeyValue, "rag_x", "..." .. "...")
_KEYSTORE = re.compile(
    r"ScenEdit_SetKeyValue\s*,?\s*\(?\s*['\"](rag_[A-Za-z0-9_]+)['\"]\s*,\s*(.+?)\)\s*(?:\n|$)",
    re.DOTALL)
_LUA_LITERAL = re.compile(r'"((?:[^"\\]|\\.)*)"|\'((?:[^\'\\]|\\.)*)\'')
_REASON_SPLIT = re.compile(r"\s+(?:because|BECAUSE|Because)\s+|\s+\|\s+|\s+--\s+")

NEGATIONS = {"not", "no", "never", "cannot", "can't", "doesn't", "don't", "didn't",
             "isn't", "aren't", "wasn't", "won't", "fails", "fail", "failed",
             "absent", "rejected", "ignored", "without", "neither", "nor",
             "nothing", "unavailable", "missing"}
STOP = {"the", "and", "for", "that", "this", "with", "are", "was", "were", "its",
        "from", "into", "when", "then", "than", "only", "also", "has", "have",
        "will", "can", "but", "all", "any", "one", "use", "using", "used"}


def normalize_key(text):
    out = _NORM.sub("_", str(text or "").lower()).strip("_")
    return re.sub(r"_+", "_", out)


def lesson_id(text, prefix="L"):
    return "{}-{}".format(prefix, hashlib.sha1(
        normalize_key(text).encode("utf-8")).hexdigest()[:8])


def now_iso():
    return time.strftime("%Y-%m-%dT%H:%M:%S")


def content_tokens(text):
    return {w.lower() for w in _WORD.findall(text or "")
            if len(w) >= 3 and w.lower() not in STOP and w.lower() not in NEGATIONS}


def polarity(text):
    """Parity of negation words. Two near-identical sentences with different
    parity are taken as contradicting each other."""
    n = sum(1 for w in _WORD.findall((text or "").lower()) if w in NEGATIONS)
    return n % 2


def jaccard(a, b):
    if not a or not b:
        return 0.0
    return len(a & b) / float(len(a | b))


def flatten_lua_string(expr):
    """Turn a Lua string expression like  "a" .. x .. "b"  into prose: keep the
    literals in order, drop the dynamic pieces."""
    parts = []
    for m in _LUA_LITERAL.finditer(expr or ""):
        lit = m.group(1) if m.group(1) is not None else m.group(2)
        lit = lit.replace("\\'", "'").replace('\\"', '"')
        if lit.strip():
            parts.append(lit.strip())
    return re.sub(r"\s+", " ", " ".join(parts)).strip()


def is_telemetry(text):
    """A readout such as 'pass=8 fail=2 iran_air=2' is state, not a lesson."""
    toks = (text or "").split()
    if not toks:
        return True
    kv = sum(1 for t in toks if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*=[^\s]*", t))
    words = sum(1 for t in toks if re.fullmatch(r"[A-Za-z][A-Za-z'\-]+", t))
    return (kv >= 2 and words < 12) or words < 5


def _split_ref(text):
    """'L-1a2b3c4d because x' -> ('L-1a2b3c4d', 'because x')."""
    m = _ID.match(text or "")
    if m:
        return m.group(1), m.group(2).strip()
    return None, (text or "").strip()


def _split_reason(text):
    t = (text or "").strip()
    m = re.match(r"(?i)^(?:because|reason\s*:)\s+(.*)$", t, re.DOTALL)
    if m:
        return "", m.group(1).strip()
    parts = _REASON_SPLIT.split(t, maxsplit=1)
    if len(parts) == 2:
        return parts[0].strip(), parts[1].strip()
    return (text or "").strip(), ""


def harvest_findings(code="", output=""):
    """Pull lesson candidates out of a script and its console output.

    Returns a list of dicts:
        kind      verified | hypothesis | disproven
        text      the claim (for a bare id reference, may be empty)
        ref       an explicit lesson id, or None
        reason    evidence or refutation detail
        tag       'harvest' or the rag_* keystore key
        evidence  'output' (printed at runtime) or 'code' (never printed)
    """
    out, seen = [], set()

    def push(kind, text, evidence, tag="harvest"):
        text = re.sub(r"\s+", " ", (text or "")).strip().strip("\"'")
        ref, rest = _split_ref(text)
        reason = ""
        if kind == "disproven":
            rest, reason = _split_reason(rest)
        elif ref:
            # RAG_VERIFIED: L-xxxx <detail>  -> the detail is evidence
            reason, rest = rest, ""
        if not ref:
            if len(rest) <= 20:
                return
            if kind == "hypothesis" and is_telemetry(rest):
                return
        key = (kind, ref or normalize_key(rest)[:120])
        if key in seen:
            return
        seen.add(key)
        out.append({"kind": kind, "text": rest[:800], "ref": ref,
                    "reason": reason[:400], "tag": tag, "evidence": evidence})

    printed = []      # (directive, normalized text) seen at runtime
    for m in _OUT_LINE.finditer(output or ""):
        d, body = m.group(1).upper(), m.group(2).strip()
        printed.append((d, normalize_key(body)))
        push(_KIND_OF[d], body, "output")

    def reached_console(directive, literal):
        probe = normalize_key(literal)[:30]
        if not probe:
            return False
        return any(d == directive and probe in t for d, t in printed)

    for expr in _print_args(code):
        dm = _DIRECTIVE_IN.search(expr)
        if not dm:
            continue
        d = dm.group(1).upper()
        lit = flatten_lua_string(expr)
        lit = re.sub(r"^\s*" + d + r"\s*:\s*", "", lit, flags=re.IGNORECASE)
        if reached_console(d, lit):
            continue                      # the runtime line already counted
        if d == "RAG_DISPROVEN":
            continue                      # an unexecuted refutation proves nothing
        # a verification that never printed is only a claim
        push("hypothesis", lit, "code")

    for m in _KEYSTORE.finditer(code or ""):
        push("hypothesis", flatten_lua_string(m.group(2)), "code", tag=m.group(1))
    return out


class LessonStore:
    """JSONL store of status-bearing lessons. Small enough to rewrite whole
    on every change; writes are atomic."""

    def __init__(self, path, max_evidence=8):
        self.path = Path(path)
        self.max_evidence = max_evidence
        self.records = {}
        self.order = []
        self.migrated = 0
        self.load()

    # -- persistence ---------------------------------------------------
    def load(self):
        self.records, self.order = {}, []
        if not self.path.exists():
            return
        legacy = 0
        for line in self.path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                rec = json.loads(line)
            except Exception:
                continue
            if not isinstance(rec, dict) or not (rec.get("text") or rec.get("id")):
                continue
            if "id" not in rec or "status" not in rec:
                legacy += 1
                rec = self._legacy(rec)
            if rec["status"] not in STATUSES:
                rec["status"] = "hypothesis"
            if rec["id"] in self.records:
                # duplicate line for one claim: keep the stronger evidence
                self._merge_dup(self.records[rec["id"]], rec)
                continue
            self.records[rec["id"]] = rec
            self.order.append(rec["id"])
        if legacy:
            self.migrated = legacy
            try:
                bak = self.path.with_name(self.path.name + ".pre_status.bak")
                if not bak.exists():
                    bak.write_bytes(self.path.read_bytes())
            except Exception:
                pass
            self.save()

    def _legacy(self, rec):
        text = (rec.get("text") or "").strip()
        tag = rec.get("tag", "harvest") or "harvest"
        return {
            "id": lesson_id(text), "status": "hypothesis", "text": text, "tag": tag,
            "source": "legacy", "legacy": True, "created": rec.get("created") or now_iso(),
            "updated": now_iso(), "evidence": [], "reason": "", "supports": 0,
            "contested": 0, "conflicts": [],
        }

    def _merge_dup(self, keep, other):
        if RANK.get(other.get("status"), 1) > RANK.get(keep.get("status"), 1):
            keep["status"] = other["status"]
        keep["evidence"] = (keep.get("evidence", []) + other.get("evidence", []))[-self.max_evidence:]

    def save(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.path.with_name(self.path.name + ".tmp")
        with tmp.open("w", encoding="utf-8") as f:
            for i in self.order:
                r = self.records.get(i)
                if r:
                    f.write(json.dumps(r, ensure_ascii=False) + "\n")
        os.replace(str(tmp), str(self.path))

    # -- reads -----------------------------------------------------------
    def get(self, lid):
        return self.records.get(lid)

    def status_of(self, lid, default=None):
        r = self.records.get(lid)
        return r["status"] if r else default

    def all(self, status=None, include_overrides=True):
        out = []
        for i in self.order:
            r = self.records[i]
            if status and r["status"] != status:
                continue
            if not include_overrides and r.get("override"):
                continue
            out.append(r)
        return out

    def stats(self):
        return Counter(r["status"] for r in self.records.values())

    def find_similar(self, text, threshold=0.8):
        """Best near-duplicate by content tokens. Returns (rec, score, same_polarity)."""
        toks = content_tokens(text)
        if len(toks) < 5:
            return None, 0.0, True
        pol = polarity(text)
        best, best_s = None, 0.0
        for r in self.records.values():
            s = jaccard(toks, content_tokens(r.get("text", "")))
            if s > best_s:
                best, best_s = r, s
        if best is None or best_s < threshold:
            return None, best_s, True
        return best, best_s, polarity(best.get("text", "")) == pol

    # -- writes ----------------------------------------------------------
    def _evidence(self, rec, status, kind, session=None, cycle=None, note=""):
        ev = {"ts": now_iso(), "status": status, "kind": kind}
        if session:
            ev["session"] = str(session)
        if cycle is not None:
            ev["cycle"] = cycle
        if note:
            ev["note"] = note[:300]
        rec.setdefault("evidence", []).append(ev)
        rec["evidence"] = rec["evidence"][-self.max_evidence:]

    def _transition(self, rec, status, kind, reason="", session=None, cycle=None):
        """Apply a status claim to an existing record. Returns the action."""
        old = rec["status"]
        self._evidence(rec, status, kind, session, cycle, reason)
        rec["updated"] = now_iso()
        if status == old:
            rec["supports"] = int(rec.get("supports", 0)) + 1
            return "reaffirmed"
        if status == "hypothesis":
            # a fresh untested claim never downgrades runtime evidence
            return "unchanged"
        if kind not in ("output", "operator", "cli"):
            return "unchanged"
        rec["status"] = status
        if status == "disproven":
            rec["reason"] = reason or rec.get("reason", "")
            return "retracted" if old == "verified" else "disproven"
        rec["reason"] = ""
        rec["contested"] = 0
        return "re-verified" if old == "disproven" else "promoted"

    def apply(self, text="", status="hypothesis", tag="harvest", source="harvest",
              kind="output", ref=None, reason="", session=None, cycle=None,
              prefix="L", override_text=None):
        """Record one claim. Returns (record, action).

        action: new | promoted | re-verified | disproven | retracted |
                reaffirmed | unchanged | conflict | unknown-ref
        """
        if status not in STATUSES:
            status = "hypothesis"
        if ref:
            rec = self.records.get(ref)
            if rec is None and override_text:
                # a curated or operator lesson the store has not seen yet:
                # keep an override record so the source file stays untouched
                rec = {"id": ref, "status": "verified", "text": override_text,
                       "tag": tag, "source": "override", "override": True,
                       "created": now_iso(), "updated": now_iso(), "evidence": [],
                       "reason": "", "supports": 0, "contested": 0, "conflicts": []}
                self.records[ref] = rec
                self.order.append(ref)
            if rec is None:
                return None, "unknown-ref"
            action = self._transition(rec, status, kind, reason, session, cycle)
            self.save()
            return rec, action

        text = (text or "").strip()
        if not text:
            return None, "unchanged"
        lid = lesson_id(text, prefix)
        rec = self.records.get(lid)
        if rec is not None:
            action = self._transition(rec, status, kind, reason, session, cycle)
            self.save()
            return rec, action

        sim, score, same = self.find_similar(text)
        if sim is not None and same and status != "hypothesis" and kind == "output":
            # the same claim in other words, now settled by a run
            action = self._transition(sim, status, kind,
                                      reason or "matched by similarity ({:.2f})".format(score),
                                      session, cycle)
            self.save()
            return sim, action

        rec = {"id": lid, "status": status if kind in ("output", "operator", "cli")
               or status == "hypothesis" else "hypothesis",
               "text": text, "tag": tag or "harvest", "source": source,
               "created": now_iso(), "updated": now_iso(), "evidence": [],
               "reason": reason if status == "disproven" else "",
               "supports": 0, "contested": 0, "conflicts": []}
        self._evidence(rec, rec["status"], kind, session, cycle, reason)
        action = "new"
        if sim is not None and not same:
            # opposite claims about the same thing
            rec["conflicts"] = [sim["id"]]
            sim.setdefault("conflicts", [])
            if lid not in sim["conflicts"]:
                sim["conflicts"].append(lid)
            if rec["status"] == "verified" and sim["status"] == "hypothesis":
                sim["status"] = "disproven"
                sim["reason"] = "contradicted by verified {}".format(lid)
                sim["updated"] = now_iso()
            elif rec["status"] == "disproven" and sim["status"] == "hypothesis":
                pass
            action = "conflict"
        self.records[lid] = rec
        self.order.append(lid)
        self.save()
        return rec, action

    def set_status(self, lid, status, reason="", kind="operator"):
        rec = self.records.get(lid)
        if rec is None or status not in STATUSES:
            return None
        rec["status"] = status
        rec["reason"] = reason if status == "disproven" else ""
        if status == "verified":
            rec["contested"] = 0
        rec["updated"] = now_iso()
        self._evidence(rec, status, kind, note=reason)
        self.save()
        return rec

    def mark_contested(self, lids, symbols, session=None, cycle=None):
        """A failing cycle that had these hypotheses in its prompt and failed
        on a symbol they name: count it against them. Never changes status."""
        syms = {s.lower() for s in symbols or [] if s}
        if not syms:
            return 0
        n = 0
        for lid in lids or []:
            r = self.records.get(lid)
            if not r or r["status"] != "hypothesis":
                continue
            low = r.get("text", "").lower()
            if any(s in low for s in syms):
                r["contested"] = int(r.get("contested", 0)) + 1
                self._evidence(r, "hypothesis", "contest", session, cycle,
                               "prompted before a failure on " + ", ".join(sorted(syms))[:120])
                n += 1
        if n:
            self.save()
        return n

    def forget(self, substring):
        needle = (substring or "").lower()
        if not needle:
            return 0
        drop = [i for i in self.order
                if needle in (self.records[i].get("text", "") + " " + self.records[i].get("tag", "")
                              + " " + i).lower()]
        for i in drop:
            self.records.pop(i, None)
        self.order = [i for i in self.order if i in self.records]
        if drop:
            self.save()
        return len(drop)

    def ingest_findings(self, findings, session=None, cycle=None, tag_prefix="",
                        resolve_text=None):
        """Apply harvest_findings() output. resolve_text(id) supplies the text
        of a curated or operator lesson referenced by id. Returns a Counter of
        actions plus a list of (action, id, text) for logging."""
        acts, log = Counter(), []
        for f in findings or []:
            tag = f.get("tag", "harvest")
            if tag_prefix:
                tag = tag_prefix + tag
            override = resolve_text(f["ref"]) if (f.get("ref") and resolve_text) else None
            rec, action = self.apply(
                text=f.get("text", ""), status=f.get("kind", "hypothesis"), tag=tag,
                source="harvest", kind=f.get("evidence", "code"), ref=f.get("ref"),
                reason=f.get("reason", ""), session=session, cycle=cycle,
                override_text=override)
            acts[action] += 1
            if rec is not None:
                log.append((action, rec["id"], rec.get("text", "")[:120]))
        return acts, log
