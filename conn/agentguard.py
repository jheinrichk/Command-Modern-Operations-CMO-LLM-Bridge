"""
conn.agentguard  -  stop when the LLM uses agents or sub-processes on its side.

Ported from the Silent Night bridge (V3.27.0 agent guard). Bridge cycles are
done by the LLM alone, directly in the conversation. After each code block is
copied, CONN clicks the code block's copy control again (so focus is on the
page, not the composer), selects all and copies the page text. It keeps only
the LLM's latest reply before its code block: everything after the bridge's
last pasted prompt, or after the previous accepted code block. Older turns,
the bridge's own prompt lines and the composer are never scanned. It then
looks for activity labels such as "Launched 2 agents", "subagent" or
"Ran 3 commands" (LLM-side code execution).

Lines that say NOT to use agents are ignored. CONN's own local helpers (the
library, the sim-control Lua) run on this PC and are not checked.

On a match the code block is NOT run in CMO. The LLM gets a plain note saying
why the bridge stopped, with the evidence and the reasons one LLM can keep
pace alone; the operator gets a warning; the stop is logged to
agent_guard_stops.jsonl. When the page text cannot be read the check is
skipped, so a failed read never stops a run.

The second half is the Lua sub-process blocker: a payload that would start a
shell or a process on this PC, delete or rename files, end the host or load a
native library is refused before injection in every mode.
"""

import json
import re
import time
from pathlib import Path

DEFAULT_MARKERS = [
    r"\b(launch|launched|launching|spawn|spawned|spawning|start|started|starting|run|ran|running|"
    r"deploy|deployed|deploying|dispatch|dispatched|use|used|using|create|created|creating)\s+"
    r"(\d+\s+|an?\s+|the\s+|parallel\s+|background\s+|separate\s+|helper\s+)*(sub-?)?agents?\b",
    r"\bsub-?agents?\b",
    r"\b(agent|sub-?agent)s?\s+(task|tool|run|call|mode|result|results|report|finished|completed|"
    r"started|launched|returned)\b",
    r"\b(sub-?tasks?|background tasks?)\s+(launched|started|running|completed|finished|returned|"
    r"created|spawned)\b",
    r"\bsub-?process(es)?\s+(launched|started|running|spawned|created)\b",
    r"\b(spawn|spawned|spawning|launch|launched|launching)\s+(a\s+|\d+\s+)?"
    r"(sub-?process(es)?|process(es)?|workers?)\b",
    r"^\s*(ran|running|executed|executing)\s+(a\s+|\d+\s+)?(commands?|scripts?|code)\b",
    r"^\s*(code interpreter|code execution|analysis tool|analyzing data|analyzed data)\b",
]
# off by default: the contract already forbids online search, and a search
# label is not an agent; switch on with agent_guard.stop_on_web_search
WEB_SEARCH_MARKERS = [
    r"^\s*(searched|searching)\s+(the\s+)?web\b",
    r"^\s*(web search|searching for|fetched|fetching)\b.*\b(results?|https?://)",
]
NEGATION = re.compile(r"\b(no|not|never|without|avoid|don't|do not|must not|should not|won't|"
                      r"will not)\b[^.\n]{0,40}$", re.IGNORECASE)

# Lua calls that reach outside CMO: shell, processes, file deletion, host
# exit, native code. Refused in every mode.
LUA_SUBPROCESS_CALLS = [
    "os.execute", "io.popen", "os.remove", "os.rename", "os.exit",
    "package.loadlib", "os.tmpname",
]


def scan_lua_subprocess(code, extra=None):
    """Return the shell / process / deletion calls present in a payload.
    Comments and string literals are ignored, so a note that says 'no
    os.execute' does not trip it."""
    stripped = _strip_lua_comments_and_strings(code or "")
    hits = []
    for name in list(LUA_SUBPROCESS_CALLS) + list(extra or []):
        # any reference outside comments and strings, called or passed on
        # (pcall(os.execute, ...), local run = io.popen)
        pat = r"(?<![\w.])" + re.escape(name).replace(r"\.", r"\s*[.:]\s*") + r"(?!\w)"
        if re.search(pat, stripped):
            hits.append(name)
    # indexed forms: os["execute"](...), io['popen']
    if re.search(r"(?<![\w.])(os|io|package)\s*\[", stripped):
        hits.append("indexed os/io/package access")
    return hits


def _strip_lua_comments_and_strings(code):
    out, i, n = [], 0, len(code)
    while i < n:
        if code.startswith("--", i):
            m = re.match(r"--\[(=*)\[", code[i:])
            if m:
                close = "]" + m.group(1) + "]"
                j = code.find(close, i + m.end())
                i = n if j < 0 else j + len(close)
            else:
                j = code.find("\n", i)
                i = n if j < 0 else j
            continue
        ch = code[i]
        if ch in "\"'":
            j = i + 1
            while j < n and code[j] != ch and code[j] != "\n":
                j += 2 if code[j] == "\\" else 1
            out.append('""')
            i = j + 1
            continue
        m = re.match(r"\[(=*)\[", code[i:])
        if m:
            close = "]" + m.group(1) + "]"
            j = code.find(close, i + m.end())
            out.append('""')
            i = n if j < 0 else j + len(close)
            continue
        out.append(ch)
        i += 1
    return "".join(out)


class AgentGuard:
    def __init__(self, cfg):
        self.cfg = cfg
        self.last_accepted_code = ""
        self.last_pasted = []          # texts pasted into the LLM input this cycle
        self.last_region = ""          # the reply region the last scan read

    def _get(self, key, default):
        v = self.cfg.get("agent_guard." + key, default) if self.cfg else default
        return default if v is None else v

    @property
    def enabled(self):
        return bool(self._get("enabled", True))

    def markers(self):
        pats = list(self._get("markers", DEFAULT_MARKERS) or DEFAULT_MARKERS)
        if self._get("stop_on_web_search", False):
            pats += WEB_SEARCH_MARKERS
        out = []
        for p in pats:
            try:
                out.append(re.compile(str(p), re.IGNORECASE))
            except re.error:
                pass
        return out

    def remember_paste(self, *texts):
        self.last_pasted = [t for t in texts if t]

    def accept(self, code):
        self.last_accepted_code = code or ""

    def region(self, page_text, code_text, contract=""):
        """The latest LLM reply before its code block, minus every line the
        bridge itself put on the page. None when it cannot be located."""
        page = str(page_text or "").replace("\r\n", "\n").replace("\r", "\n")
        code_lines = [l.strip() for l in str(code_text or "").split("\n") if l.strip()]
        anchors = [l for l in code_lines if len(l) >= 12]
        if not page.strip() or not anchors:
            return None
        end = page.rfind(anchors[0])
        if end < 0:
            return None
        before = page[:end]
        start = None
        prev = [l.strip() for l in self.last_accepted_code.split("\n") if len(l.strip()) >= 8]
        if prev:
            k = before.rfind(prev[-1])
            if k >= 0:
                start = k + len(prev[-1])
        for text in self.last_pasted:
            lines = [l.strip() for l in str(text).split("\n") if len(l.strip()) >= 8]
            if lines:
                k = before.rfind(lines[-1])
                if k >= 0 and (start is None or k + len(lines[-1]) > start):
                    start = k + len(lines[-1])
        if start is None:
            fb = int(self._get("fallback_chars", 0) or 0)
            if fb <= 0:
                return None
            start = max(0, len(before) - fb)
        known = set()
        for block in [contract, code_text, self.last_accepted_code] + list(self.last_pasted):
            for line in str(block or "").split("\n"):
                if line.strip():
                    known.add(line.strip())
        return "\n".join(l.strip() for l in before[start:].split("\n")
                         if l.strip() and l.strip() not in known)

    def scan(self, region):
        self.last_region = str(region or "")
        evidence, rx = [], self.markers()
        for line in str(region or "").split("\n"):
            for r in rx:
                m = r.search(line)
                if not m:
                    continue
                if NEGATION.search(line[:m.start()]):
                    continue
                evidence.append(line[:200])
                break
            if len(evidence) >= 10:
                break
        return evidence

    @staticmethod
    def note(evidence):
        lines = [
            "CMO_LLM_BRIDGE_STOPPED: AGENT_OR_SUB_PROCESS_USE_DETECTED",
            "The bridge stopped before running your last code block in CMO. Your last reply showed "
            "signs of agents, subagents, subtasks or sub-processes on your side:",
        ]
        lines += ["  - " + e for e in evidence[:10]]
        lines += [
            "Bridge cycles must be done by you alone, directly in this conversation. This rule covers "
            "work on your side only; the bridge's own local helpers (the library, sim control) are "
            "part of the bridge and are not affected.",
            "",
            "You do not need extra agents or processes to keep pace. The bridge gives you what a "
            "cycle needs:",
            "- Live CMO access: every Lua block you return runs in the open scenario through the Lua "
            "console, and the console output comes back to you each cycle.",
            "- Evidence on request: BRIDGE_ATTACH: STATUS, AALOG, MAPSHOT, EXCEPTIONLOG or LUAHISTORY "
            "brings the scenario state, the after-action log or a map screenshot with the next prompt.",
            "- Knowledge: each prompt carries RETRIEVED CMO CONTEXT from the local library: the v4 "
            "reference, verified lessons from this build, recipes and the DB3000 v515 catalog. Ask for "
            "anything missing with '-- BRIDGE_QUERY: <KIND> <ARGS>' lines (API, PROPS, PARAMS, ENUM, "
            "EXAMPLES, DB, DBID, LOADOUTS, LESSONS); a reply of query lines alone is answered at once "
            "with no CMO run.",
            "- Pace: the bridge waits for each reply and every cycle is one bounded script, so one LLM "
            "working directly has time for every cycle.",
            "",
            "When the operator restarts the bridge, work directly in this conversation: read the "
            "retrieved context first, query the library when unsure, then return one fenced lua code "
            "block per cycle. No reply is needed now; the bridge is stopped and does not read it.",
        ]
        return "\n".join(lines)

    def record_stop(self, folder, cycle, evidence, region=None):
        # keep the evidence region: callers pass none, the last scan has it
        region = region or self.last_region
        rec = {"stopped_at": time.strftime("%Y-%m-%d %H:%M:%S"), "cycle": cycle,
               "evidence": evidence}
        try:
            folder = Path(folder)
            folder.mkdir(parents=True, exist_ok=True)
            with (folder / "agent_guard_stops.jsonl").open("a", encoding="utf-8") as f:
                f.write(json.dumps(rec, sort_keys=True) + "\n")
            (folder / "agent_guard_last_region.txt").write_text(
                "cycle {} at {}\n\n{}\n".format(cycle, rec["stopped_at"], region or ""),
                encoding="utf-8")
        except Exception:
            pass
        return rec

    def save_region(self, folder, cycle, region):
        if not self._get("save_region", True):
            return
        try:
            folder = Path(folder)
            folder.mkdir(parents=True, exist_ok=True)
            (folder / "agent_guard_last_region.txt").write_text(
                "cycle {} at {}\n\n{}\n".format(cycle, time.strftime("%Y-%m-%d %H:%M:%S"),
                                                region or ""), encoding="utf-8")
        except Exception:
            pass
