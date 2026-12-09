# Skilliks AI

The MaluOS Implementation Manager: the application that carries a small or mid-sized company
from the first discovery conversation, before it has any installation, into a
customer-controlled [MaluOS](https://github.com/maludb/maluos) implementation, and then
supports continuous improvement. It preserves the business context, the architecture
decisions, the backlog, the tests, the approvals and the module knowledge all the way.

It runs in two modes from one codebase:

- **Consultant mode**, at skilliks.ai: many isolated customer organizations, each with its
  projects and the consultants assigned to it. Discovery happens here.
- **Customer mode**, on the customer's own MaluOS: installed with the Business kernel. The
  project is handed over whole, with its history, and continues there.

| Document | What it is |
|---|---|
| [docs/maluos-implementation-methodology.md](docs/maluos-implementation-methodology.md) | The methodology: lifecycle, roles, decision rights, the iterative process, the six records |
| [docs/maluos-implementation-manager.md](docs/maluos-implementation-manager.md) | The build specification: requirements, acceptance tests AT-01 to AT-22, milestones M0 to M6 |
| [docs/plan.md](docs/plan.md) | Where the build stands, the owner's decisions, the open questions |
| [docs/methodology-format.md](docs/methodology-format.md) | The format of the seed data in `methodology/` |

**Status (2026-12-09):** specification received; the discovery questionnaire is drafted as
data. There is no application yet. See [docs/plan.md](docs/plan.md).

## What is here

```
methodology/    the discovery questionnaire, its decisions, the project phases, the Definition of Done
skilliks/       the loader and validator
bin/skilliks    validate the methodology, print it
tests/          python3 -m unittest discover -s tests
docs/           the methodology, the specification, the plan
```

```
bin/skilliks validate        # ok: 9 areas, 79 questions, 22 decisions
bin/skilliks outline         # the discovery areas
bin/skilliks outline 5       # one area's questions and the decisions they lead to
```

Needs Python 3.12 or later and PyYAML (`python3-yaml`).

## Licence

MIT. See [LICENSE](LICENSE).
