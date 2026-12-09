# Skilliks AI

A project management system for [MaluOS](https://github.com/maludb/maluos) that carries an
implementation from its very first day: before there is a module list or an installation,
starting with who the stakeholders are.

It is for a consulting team, or a single consultant, starting a project for a small to
mid-sized company. The implementation methodology is an ordered set of phases; each phase has a
survey that answers its fundamental questions and exit criteria that say when it is finished.

| # | Phase |
|---|---|
| 1 | Identify the project owner and high-level stakeholders |
| 2 | Determine the network topology: on-premises, cloud, hybrid; local or API inference |
| 3 | Identify the business structure, department experts and module owners |
| 4 | Identify the project modules |
| 5 | Install the core application |
| 6 | Begin sprints |

**Status (2026-12-09):** the project is set up and the methodology is drafted as data. There is
no application yet. See [docs/plan.md](docs/plan.md).

## What is here

```
methodology/    the phases and their surveys, as YAML (docs/methodology-format.md)
skilliks/       the loader and validator
bin/skilliks    validate the methodology, print it
tests/          python3 -m unittest discover -s tests
docs/plan.md    the plan, the milestones and the open questions
```

```
bin/skilliks validate        # ok: 6 phases, 69 questions
bin/skilliks outline         # the phases
bin/skilliks outline 2       # one phase's survey and exit criteria
```

Needs Python 3.12 or later and PyYAML (`python3-yaml`).

## Licence

MIT. See [LICENSE](LICENSE).
