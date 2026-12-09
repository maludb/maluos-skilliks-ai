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

    def test_the_nine_discovery_areas(self):
        self.assertEqual(
            [a["key"] for a in self.doc["areas"]],
            ["goals", "people", "hosting", "topology", "inference",
             "applications", "integrations", "operations", "readiness"],
        )

    def test_the_five_project_phases(self):
        self.assertEqual(
            [p["key"] for p in self.doc["project_phases"]],
            ["discovery", "foundation", "implementation", "operation", "archived"],
        )

    def test_no_sprint_vocabulary(self):
        # The specification (2.2): Iteration is the term; there is no Sprint.
        for area in self.doc["areas"]:
            for _, q in m.questions(area):
                self.assertNotIn("sprint", (q["id"] + q["prompt"]).lower())


class Checks(unittest.TestCase):
    """Each kind of mistake is reported."""

    def setUp(self):
        self.doc = copy.deepcopy(Shipped_doc())

    def problems(self):
        return "\n".join(m.check(self.doc))

    def area(self, key):
        return next(a for a in self.doc["areas"] if a["key"] == key)

    def q(self, key, qid):
        for _, q in m.questions(self.area(key)):
            if q["id"] == qid:
                return q
        raise KeyError(qid)

    def test_duplicate_question_id(self):
        self.q("hosting", "deployment_profile")["id"] = "client_name"
        self.assertIn("'client_name' is already used", self.problems())

    def test_order_follows_the_index(self):
        self.area("hosting")["order"] = 9
        self.assertIn("order is 9, expected 3", self.problems())

    def test_duplicate_area_key(self):
        self.area("hosting")["key"] = "goals"
        self.assertIn("area key 'goals' is used twice", self.problems())

    def test_unknown_type(self):
        self.q("goals", "client_name")["type"] = "string"
        self.assertIn("type 'string'", self.problems())

    def test_choice_needs_options(self):
        del self.q("hosting", "deployment_profile")["options"]
        self.assertIn("needs at least two options", self.problems())

    def test_when_value_must_be_an_option(self):
        self.q("hosting", "cloud_provider")["when"] = {"question": "deployment_profile", "is": "colocation"}
        self.assertIn("cannot have", self.problems())

    def test_when_must_look_back(self):
        self.q("goals", "budget_known")["when"] = {"question": "deployment_profile", "is": "cloud"}
        self.assertIn("not an earlier question", self.problems())

    def test_unknown_record(self):
        self.q("topology", "components")["record"] = "server"
        self.assertIn("record 'server'", self.problems())

    def test_no_list_inside_a_list(self):
        self.q("topology", "components")["fields"][0]["type"] = "list"
        self.assertIn("field 'name': type 'list'", self.problems())

    def test_misspelt_key(self):
        self.q("goals", "client_name")["requried"] = True
        self.assertIn("unknown key 'requried'", self.problems())

    def test_role_must_be_a_methodology_role(self):
        self.q("people", "system_owner")["role"] = "project_owner"
        self.assertIn("role 'project_owner' is not a role", self.problems())

    def test_unit_belongs_to_a_number(self):
        self.q("goals", "client_name")["unit"] = "people"
        self.assertIn("unit on a text", self.problems())

    def test_area_needs_decisions(self):
        del self.area("operations")["decisions"]
        self.assertIn("08-operations.yaml: no decisions", self.problems())

    def test_decision_owner_must_be_a_role(self):
        self.area("hosting")["decisions"][0]["owner"] = "consultant"
        self.assertIn("owner 'consultant' is not a role", self.problems())

    def test_decision_record_is_charter_or_blueprint(self):
        self.area("hosting")["decisions"][0]["record"] = "backlog"
        self.assertIn("record must be one of ['blueprint', 'charter']", self.problems())

    def test_decision_informed_by_a_real_question(self):
        self.area("hosting")["decisions"][0]["informed_by"] = ["hosting_model"]
        self.assertIn("informed_by 'hosting_model' is not a question", self.problems())

    def test_decision_needs_informed_by(self):
        self.area("hosting")["decisions"][0]["informed_by"] = []
        self.assertIn("informed_by must list at least one question", self.problems())

    def test_duplicate_decision_id(self):
        self.area("topology")["decisions"][0]["id"] = "deployment_profile"
        self.assertIn("decision 'deployment_profile': the id is already used", self.problems())

    def test_project_phase_needs_ready_when(self):
        del self.doc["project_phases"][0]["ready_when"]
        self.assertIn("project phase 'discovery': no ready_when", self.problems())

    def test_duplicate_project_phase(self):
        self.doc["project_phases"][1]["key"] = "discovery"
        self.assertIn("project phase 'discovery' is listed twice", self.problems())

    def test_definition_of_done_is_required(self):
        self.doc["definition_of_done"] = []
        self.assertIn("definition_of_done must be a list", self.problems())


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
