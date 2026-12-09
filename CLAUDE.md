# maluos-skilliks-ai

Skilliks AI: a project management system for MaluOS built around our implementation
methodology, for consultants starting a project at a small to mid-sized company. Plan,
milestones and open questions: `docs/plan.md`. Read it first; the owner is still adding
requirements.

- **The methodology is data.** Phases, survey questions and exit criteria live in
  `methodology/` (format: `docs/methodology-format.md`). A new step or question is an edit
  there, never code. Run `bin/skilliks validate` after every edit.
- **Ids are permanent.** A phase `key` and a question `id` are what stored answers hang on.
  Reword prompts freely; never rename or reuse an id.
- **The survey questions are a draft** written from the owner's one-line description of each
  step. Treat the owner's wording as the authority when it arrives.
- **Decided (docs/plan.md, "Decisions"):** a shared system at skilliks.ai for many consulting
  firms; a project can move whole to the client's MaluOS after phase 5; so it is a MaluOS
  application (PHP, HTMX, PostgreSQL, the `maludb-os-integration` contract), multi-tenant, with
  project export/import. Only consultants sign in. Sprints are built here, not in
  `maludb-os-projects`.
- **Test:** `python3 -m unittest discover -s tests`. A new validator rule gets a test in
  `tests/test_methodology.py` that breaks the shipped methodology in that one way.
- GitHub: `maludb/maluos-skilliks-ai`. Nothing goes under `github.com/maluos` (not ours).
