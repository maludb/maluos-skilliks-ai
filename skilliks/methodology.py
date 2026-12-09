"""Load and check the methodology (methodology/methodology.yaml and its phases).

The format is described in docs/methodology-format.md. check() returns a list
of problems, each "file: message"; an empty list means the methodology is sound.
"""

from pathlib import Path

import yaml

SCALAR_TYPES = {"text", "longtext", "number", "date", "boolean", "choice", "multi", "person"}
TYPES = SCALAR_TYPES | {"list"}
PHASE_KEYS = {"key", "order", "title", "purpose", "depends_on", "produces", "repeats", "exit", "survey"}
QUESTION_KEYS = {"id", "type", "prompt", "required", "options", "when", "role", "record", "fields"}


class MethodologyError(Exception):
    pass


def load(root):
    """Return the methodology as a dict, with each phase file read into "phases"."""
    root = Path(root)
    index = root / "methodology.yaml"
    try:
        doc = yaml.safe_load(index.read_text())
    except (OSError, yaml.YAMLError) as e:
        raise MethodologyError(f"{index}: {e}") from e
    if not isinstance(doc, dict):
        raise MethodologyError(f"{index}: not a mapping")
    phases = []
    for rel in doc.get("phases") or []:
        path = root / str(rel)
        try:
            phase = yaml.safe_load(path.read_text())
        except (OSError, yaml.YAMLError) as e:
            raise MethodologyError(f"{path}: {e}") from e
        if not isinstance(phase, dict):
            raise MethodologyError(f"{path}: not a mapping")
        phase["_file"] = str(rel)
        phases.append(phase)
    doc["phases"] = phases
    return doc


def questions(phase):
    """Yield (section title, question) for every question of a phase."""
    for section in phase.get("survey") or []:
        if not isinstance(section, dict):
            continue
        for q in section.get("questions") or []:
            if isinstance(q, dict):
                yield section.get("section"), q


def check(doc):
    problems = []
    records = doc.get("records") or {}
    if not isinstance(doc.get("version"), int):
        problems.append("methodology.yaml: version must be an integer")
    if not doc["phases"]:
        problems.append("methodology.yaml: no phases")

    seen_keys = {}      # phase key -> order
    answers = {}        # question id -> question, across the whole methodology
    for n, phase in enumerate(doc["phases"], start=1):
        f = phase["_file"]

        def bad(msg, f=f):
            problems.append(f"{f}: {msg}")

        for k in set(phase) - PHASE_KEYS - {"_file"}:
            bad(f"unknown key '{k}'")
        key = phase.get("key")
        if not isinstance(key, str) or not key.replace("_", "").isalnum() or key != key.lower():
            bad("key must be lower-case letters, digits and underscores")
        elif key in seen_keys:
            bad(f"phase key '{key}' is used twice")
        if phase.get("order") != n:
            bad(f"order is {phase.get('order')!r}, expected {n} (its place in methodology.yaml)")
        for k in ("title", "purpose"):
            if not isinstance(phase.get(k), str) or not phase[k].strip():
                bad(f"{k} is missing")
        for dep in phase.get("depends_on") or []:
            if dep not in seen_keys:
                bad(f"depends_on '{dep}' is not an earlier phase")
        for rec in phase.get("produces") or []:
            if rec not in records:
                bad(f"produces '{rec}', which methodology.yaml does not list under records")
        if not phase.get("exit"):
            bad("no exit criteria")
        if not phase.get("survey"):
            bad("no survey")
        for section in phase.get("survey") or []:
            if not isinstance(section, dict) or not section.get("section") or not section.get("questions"):
                bad("every survey entry needs a section title and questions")

        for _, q in questions(phase):
            qid = q.get("id")
            if not isinstance(qid, str) or not qid:
                bad("a question has no id")
                continue
            if qid in answers:
                bad(f"question id '{qid}' is already used")
            _check_question(q, f"question '{qid}'", bad, records, top=True)
            when = q.get("when")
            if when is not None:
                _check_when(when, qid, answers, bad)
            answers[qid] = q
        if isinstance(key, str):
            seen_keys.setdefault(key, n)
    return problems


def _check_question(q, where, bad, records, top):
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
    if "role" in q and qtype != "person":
        bad(f"{where}: role on a {qtype}")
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
            _check_question(field, f"{where} field '{fid}'", bad, records, top=False)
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
