"""Run with: python3 -m unittest discover -s tests"""

import copy
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from skilliks import methodology as m  # noqa: E402


class Shipped(unittest.TestCase):
    """The methodology in this repository."""

    @classmethod
    def setUpClass(cls):
        cls.doc = m.load(ROOT / "methodology")

    def test_is_sound(self):
        self.assertEqual(m.check(self.doc), [])

    def test_the_owners_six_steps(self):
        self.assertEqual(
            [p["key"] for p in self.doc["phases"]],
            ["stakeholders", "topology", "business_structure", "modules", "core_install", "sprints"],
        )


class Checks(unittest.TestCase):
    """Each kind of mistake is reported."""

    def setUp(self):
        self.doc = copy.deepcopy(Shipped_doc())

    def problems(self):
        return "\n".join(m.check(self.doc))

    def q(self, phase, qid):
        for _, q in m.questions(self.doc["phases"][phase]):
            if q["id"] == qid:
                return q
        raise KeyError(qid)

    def test_duplicate_question_id(self):
        self.q(1, "hosting_model")["id"] = "client_name"
        self.assertIn("'client_name' is already used", self.problems())

    def test_order_follows_the_index(self):
        self.doc["phases"][2]["order"] = 9
        self.assertIn("order is 9, expected 3", self.problems())

    def test_depends_on_must_be_earlier(self):
        self.doc["phases"][0]["depends_on"] = ["sprints"]
        self.assertIn("'sprints' is not an earlier phase", self.problems())

    def test_unknown_type(self):
        self.q(0, "client_name")["type"] = "string"
        self.assertIn("type 'string'", self.problems())

    def test_choice_needs_options(self):
        del self.q(1, "hosting_model")["options"]
        self.assertIn("needs at least two options", self.problems())

    def test_when_value_must_be_an_option(self):
        self.q(1, "hybrid_split")["when"] = {"question": "hosting_model", "is": "colocation"}
        self.assertIn("cannot have", self.problems())

    def test_when_must_look_back(self):
        self.q(0, "budget_known")["when"] = {"question": "hosting_model", "is": "cloud"}
        self.assertIn("not an earlier question", self.problems())

    def test_unknown_record(self):
        self.q(1, "nodes")["record"] = "server"
        self.assertIn("record 'server'", self.problems())

    def test_no_list_inside_a_list(self):
        self.q(1, "nodes")["fields"][0]["type"] = "list"
        self.assertIn("field 'name': type 'list'", self.problems())

    def test_misspelt_key(self):
        self.q(0, "client_name")["requried"] = True
        self.assertIn("unknown key 'requried'", self.problems())


class Applies(unittest.TestCase):
    def test_conditions(self):
        q = {"when": {"question": "hosting_model", "in": ["cloud", "hybrid"]}}
        self.assertTrue(m.applies(q, {"hosting_model": "hybrid"}))
        self.assertFalse(m.applies(q, {"hosting_model": "on-premises"}))
        self.assertFalse(m.applies(q, {}))
        self.assertTrue(m.applies({}, {}))
        q = {"when": {"question": "providers", "is": "AWS"}}
        self.assertTrue(m.applies(q, {"providers": ["Azure", "AWS"]}))


_doc = None


def Shipped_doc():
    global _doc
    if _doc is None:
        _doc = m.load(ROOT / "methodology")
    return _doc


if __name__ == "__main__":
    unittest.main()
