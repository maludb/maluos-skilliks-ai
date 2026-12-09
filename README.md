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
| [docs/phase0-memory-model.md](docs/phase0-memory-model.md) | What the application remembers, the questions it answers, the build order |
| [docs/skilliks-design.md](docs/skilliks-design.md) | The schema: every table, its provenance, the rules the database enforces |
| [docs/skilliks-mcp-tool-surface.md](docs/skilliks-mcp-tool-surface.md) · [docs/skilliks-action-manifest.md](docs/skilliks-action-manifest.md) | Every read tool, screen and action |
| [docs/m0-platform-inventory.md](docs/m0-platform-inventory.md) | What the MaluOS kernel provides, and what the application must own |

**Status (2026-12-09):** the design is written: the whole schema, the tool surface and the
action manifest. There is no application code yet. See [docs/plan.md](docs/plan.md).

## What is here

```
db/             the schema: 17 migrations, loaded in order by the kernel's installer
maludb-os.json  the registration the kernel installs from
os/expert.md    the Implementation Coordinator's job description
methodology/    the discovery questionnaire, its decisions, the project phases, the Definition of Done
skilliks/       the loader and validator
bin/skilliks    validate the methodology, print it
tests/          python3 -m unittest discover -s tests; tests/phase1/run.sh (the schema's rules)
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
