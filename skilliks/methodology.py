"""Load and check the methodology (methodology/methodology.yaml and its discovery areas).

The format is described in docs/methodology-format.md. check() returns a list
of problems, each "file: message"; an empty list means the methodology is sound.
"""

from pathlib import Path

import yaml

SCALAR_TYPES = {"text", "longtext", "number", "date", "boolean", "choice", "multi", "person", "attachment"}
TYPES = SCALAR_TYPES | {"list"}
AREA_KEYS = {"key", "order", "title", "purpose", "produces", "decisions", "survey"}
QUESTION_KEYS = {"id", "type", "prompt", "required", "options", "when", "role", "record", "fields", "unit"}
DECISION_KEYS = {"id", "question", "owner", "record", "informed_by"}
DECISION_RECORDS = {"charter", "blueprint"}
PROJECT_PHASE_KEYS = {"key", "title", "steps", "ready_when"}


class MethodologyError(Exception):
    pass


def load(root):
    """Return the methodology as a dict, with each area file read into "areas"."""
    root = Path(root)
    index = root / "methodology.yaml"
    try:
        doc = yaml.safe_load(index.read_text())
    except (OSError, yaml.YAMLError) as e:
        raise MethodologyError(f"{index}: {e}") from e
    if not isinstance(doc, dict):
        raise MethodologyError(f"{index}: not a mapping")
    areas = []
    for rel in doc.get("areas") or []:
        path = root / str(rel)
        try:
            area = yaml.safe_load(path.read_text())
        except (OSError, yaml.YAMLError) as e:
            raise MethodologyError(f"{path}: {e}") from e
        if not isinstance(area, dict):
            raise MethodologyError(f"{path}: not a mapping")
        area["_file"] = str(rel)
        areas.append(area)
    doc["areas"] = areas
    return doc


def questions(area):
    """Yield (section title, question) for every question of an area."""
    for section in area.get("survey") or []:
        if not isinstance(section, dict):
            continue
        for q in section.get("questions") or []:
            if isinstance(q, dict):
                yield section.get("section"), q


def check(doc):
    problems = []
    records = doc.get("records") or {}
    roles = doc.get("roles") or {}
    if not isinstance(doc.get("version"), int):
        problems.append("methodology.yaml: version must be an integer")
    if not roles:
        problems.append("methodology.yaml: no roles")
    if not doc["areas"]:
        problems.append("methodology.yaml: no areas")
    _check_index(doc, problems)

    seen_keys = set()
    answers = {}        # question id -> question, across the whole questionnaire
    decisions = []      # (file, decision), checked once every question is known
    for n, area in enumerate(doc["areas"], start=1):
        f = area["_file"]

        def bad(msg, f=f):
            problems.append(f"{f}: {msg}")

        for k in set(area) - AREA_KEYS - {"_file"}:
            bad(f"unknown key '{k}'")
        key = area.get("key")
        if not _is_key(key):
            bad("key must be lower-case letters, digits and underscores")
        elif key in seen_keys:
            bad(f"area key '{key}' is used twice")
        else:
            seen_keys.add(key)
        if area.get("order") != n:
            bad(f"order is {area.get('order')!r}, expected {n} (its place in methodology.yaml)")
        for k in ("title", "purpose"):
            if not isinstance(area.get(k), str) or not area[k].strip():
                bad(f"{k} is missing")
        for rec in area.get("produces") or []:
            if rec not in records:
                bad(f"produces '{rec}', which methodology.yaml does not list under records")
        if not area.get("survey"):
            bad("no survey")
        for section in area.get("survey") or []:
            if not isinstance(section, dict) or not section.get("section") or not section.get("questions"):
                bad("every survey entry needs a section title and questions")
        if not area.get("decisions"):
            bad("no decisions")
        for d in area.get("decisions") or []:
            decisions.append((f, d))

        for _, q in questions(area):
            qid = q.get("id")
            if not isinstance(qid, str) or not qid:
                bad("a question has no id")
                continue
            if qid in answers:
                bad(f"question id '{qid}' is already used")
            _check_question(q, f"question '{qid}'", bad, records, roles, top=True)
            when = q.get("when")
            if when is not None:
                _check_when(when, qid, answers, bad)
            answers[qid] = q

    seen_decisions = set()
    for f, d in decisions:
        did = d.get("id") if isinstance(d, dict) else None
        if not isinstance(did, str) or not did:
            problems.append(f"{f}: a decision has no id")
            continue
        where = f"{f}: decision '{did}'"
        if did in seen_decisions:
            problems.append(f"{where}: the id is already used")
        seen_decisions.add(did)
        for k in set(d) - DECISION_KEYS:
            problems.append(f"{where}: unknown key '{k}'")
        if not isinstance(d.get("question"), str) or not d["question"].strip():
            problems.append(f"{where}: no question")
        if d.get("owner") not in roles:
            problems.append(f"{where}: owner {d.get('owner')!r} is not a role in methodology.yaml")
        if d.get("record") not in DECISION_RECORDS:
            problems.append(f"{where}: record must be one of {sorted(DECISION_RECORDS)}")
        informed = d.get("informed_by")
        if not isinstance(informed, list) or not informed:
            problems.append(f"{where}: informed_by must list at least one question")
            continue
        for qid in informed:
            if qid not in answers:
                problems.append(f"{where}: informed_by '{qid}' is not a question")
    return problems


def _is_key(key):
    return isinstance(key, str) and key.replace("_", "").isalnum() and key == key.lower()


def _check_index(doc, problems):
    """The parts of methodology.yaml that are not the questionnaire."""
    def bad(msg):
        problems.append(f"methodology.yaml: {msg}")

    phases = doc.get("project_phases")
    if not isinstance(phases, list) or not phases:
        bad("no project_phases")
        phases = []
    seen = set()
    for n, ph in enumerate(phases, start=1):
        key = ph.get("key") if isinstance(ph, dict) else None
        if not _is_key(key):
            bad("a project phase needs a lower-case key")
            continue
        if key in seen:
            bad(f"project phase '{key}' is listed twice")
        seen.add(key)
        for k in set(ph) - PROJECT_PHASE_KEYS:
            bad(f"project phase '{key}': unknown key '{k}'")
        if not isinstance(ph.get("title"), str) or not ph["title"].strip():
            bad(f"project phase '{key}': no title")
        ready = ph.get("ready_when") or []
        if n < len(phases) and not ready:
            bad(f"project phase '{key}': no ready_when checks for leaving it")
        if not isinstance(ready, list) or not all(isinstance(r, str) and r.strip() for r in ready):
            bad(f"project phase '{key}': ready_when must be a list of sentences")
    done = doc.get("definition_of_done")
    if not isinstance(done, list) or not done or not all(isinstance(d, str) and d.strip() for d in done):
        bad("definition_of_done must be a list of sentences")


def _check_question(q, where, bad, records, roles, top):
    for k in set(q) - QUESTION_KEYS:
        bad(f"{where}: unknown key '{k}'")
    qtype = q.get("type")
    allowed = TYPES if top else SCALAR_TYPES
    if qtype not in allowed:
        bad(f"{where}: type {qtype!r} is not one of {sorted(allowed)}")
        return
    if not isinstance(q.get("prompt"), str) or not q["prompt"].strip():
        bad(f"{where}: no prompt")
    options = q.get("options")
    if qtype in ("choice", "multi"):
        if not isinstance(options, list) or len(options) < 2:
            bad(f"{where}: a {qtype} needs at least two options")
        elif len(set(map(str, options))) != len(options):
            bad(f"{where}: an option is repeated")
    elif options is not None:
        bad(f"{where}: options on a {qtype}")
    if "role" in q:
        if qtype != "person":
            bad(f"{where}: role on a {qtype}")
        elif q["role"] not in roles:
            bad(f"{where}: role '{q['role']}' is not a role in methodology.yaml")
    if "unit" in q and qtype != "number":
        bad(f"{where}: unit on a {qtype}")
    if qtype == "list":
        fields = q.get("fields")
        if not isinstance(fields, list) or not fields:
            bad(f"{where}: a list needs fields")
            return
        if "record" in q and q["record"] not in records:
            bad(f"{where}: record '{q['record']}' is not listed in methodology.yaml")
        ids = set()
        for field in fields:
            fid = field.get("id") if isinstance(field, dict) else None
            if not fid:
                bad(f"{where}: a field has no id")
                continue
            if fid in ids:
                bad(f"{where}: field id '{fid}' is used twice")
            ids.add(fid)
            if "when" in field:
                bad(f"{where}: field '{fid}' has a condition; only questions may")
            _check_question(field, f"{where} field '{fid}'", bad, records, roles, top=False)
    elif "record" in q or "fields" in q:
        bad(f"{where}: record and fields belong to a list")


def _check_when(when, qid, answers, bad):
    where = f"question '{qid}'"
    if not isinstance(when, dict) or "question" not in when or ("is" in when) == ("in" in when):
        bad(f"{where}: when needs 'question' and exactly one of 'is' or 'in'")
        return
    other = answers.get(when["question"])
    if other is None:
        bad(f"{where}: when refers to '{when['question']}', which is not an earlier question")
        return
    if "in" in when and not isinstance(when["in"], list):
        bad(f"{where}: when 'in' must be a list")
        return
    values = when["in"] if "in" in when else [when["is"]]
    otype = other.get("type")
    if otype == "boolean":
        ok = all(isinstance(v, bool) for v in values)
    elif otype in ("choice", "multi"):
        ok = all(v in (other.get("options") or []) for v in values)
    else:
        bad(f"{where}: when refers to a {otype}; only boolean, choice and multi can be tested")
        return
    if not ok:
        bad(f"{where}: when tests a value that '{when['question']}' cannot have")


def applies(question, given):
    """Whether a question is asked, given the answers so far ({id: value})."""
    when = question.get("when")
    if not when:
        return True
    got = given.get(when["question"])
    wanted = when["in"] if "in" in when else [when["is"]]
    if isinstance(got, list):          # a multi: any chosen option matches
        return any(v in wanted for v in got)
    return got in wanted
