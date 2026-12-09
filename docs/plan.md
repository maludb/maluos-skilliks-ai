# Skilliks AI: the plan

Started 2026-12-09. Status: Phase 0 approved; Phase 1 (the whole schema, the MCP tool surface,
the action manifest, the registration file, the first build specs) is written and awaits the
owner's approval. No PHP yet: the builder's order forbids it before that approval.

## The authority

Two documents from the owner (both dated 2026-12-08, added here 2026-12-09) define the
product, and this plan does not restate them:

- [The methodology](maluos-implementation-methodology.md): the eight-step lifecycle, the
  roles and decision rights, the iterative delivery process, the six records.
- [The specification](maluos-implementation-manager.md): the requirements (IAM, APR, UX, DIS,
  ARC, APP, INS, BLG, ITR, VAL, REL, KNO, DOC, AGT, API, XFR, NFR), the acceptance tests
  AT-01 to AT-22 and the milestones M0 to M6.

Where this plan or anything in `methodology/` disagrees with them, they win. This plan
records only where the build stands, the owner's decisions, and what is open.

## What it is, in one paragraph

Skilliks AI is the MaluOS Implementation Manager. skilliks.ai is its consultant mode: a
MaluOS installation holding many isolated customer organizations, where discovery is done
before the customer has anything installed. When the customer's Business kernel is installed,
the Manager is installed with it, the project is handed over under the authority-transfer
protocol, and everyone continues there. A customer may also stay on skilliks.ai.

## Decisions (the owner)

2026-12-09, first session:

1. **It runs as a shared system at skilliks.ai**, serving many consultants and consulting
   firms, each with many customer projects.
2. **After the baseline is installed a project preferably moves to the customer's hardware**,
   but a customer may stay on skilliks.ai.
3. **Iterations (sprints) are built here.** `maludb-os-projects` is for the projects a
   customer runs for its own customers.
4. *(Superseded by section 8 of the specification.)* The AI features are the Implementation
   Coordinator Agent and the Module Specialist Agents, with the tool contract given there.
5. *(Reversed, decision 12.)* Only the consultant answers.
6. **The name is Skilliks AI.**
7. **skilliks.ai will be a MaluOS installation, but does not exist yet.** The owner installs
   it once there is a working version. Its kernel signs people in; the application carries no
   accounts of its own. Until then the application is built and proven on the development
   kernel (see `CLAUDE.md`).
8. **Organizations are enrolled by hand** on skilliks.ai; no self-service sign-up for now.
9. **After the handoff everyone works on the customer's installation**, the consultant by
   delegated access granted there.
10. **The repository is public.**

2026-12-09, on receiving the two documents:

11. **Skilliks AI is the Implementation Manager** of the specification; skilliks.ai is its
    consultant mode.
12. **The customer's people sign in on skilliks.ai before the handoff.** Approvals are made
    by the authenticated, authorized person and never recorded on their behalf (APR-01).
13. **The tenant is the customer organization.** A consulting firm is not a tenant: its
    consultants hold explicit memberships in each customer organization and project they
    serve (specification 2.1, IAM-03).
14. **The two documents are published in this repository.**

2026-12-09, on Phase 0:

15. **[Phase 0](phase0-memory-model.md) is approved:** the memory model, the two layers of
    roles, the slice order. This settles inventory decisions A (the application owns customer
    organizations, memberships and delegation) and B (a default application first boot
    installs).
16. **The catalog key is `skilliks`.**
17. **`iterations` takes the shape of Projects' `sprints`** under the specification's name,
    with columns appended; `backlog_items` is a new table.
18. **The tenant table is `customer_organizations`.**

2026-12-09, on Phase 1:

19. **Phase 1 is approved:** the schema, the tool surface, the action manifest, and the six
    choices of section 5 of [the design](skilliks-design.md). That settles inventory decisions
    C (JSON API for the handoff and callbacks only), D (agents run in the kernel) and E (the
    application's own instance keypair).
20. **`skilliks.skilliks.ai` is acceptable** as the application's host name on skilliks.ai.
21. **Build specs for slices 5 onward are written at the start of M2 and M3**, not now.

### What follows from them

- **Stack:** a MaluOS application to the house contract (PHP, HTMX, PostgreSQL,
  `maludb-os-integration`), which is the direction section 15 of the specification proposes.
- **Vocabulary:** the specification's, everywhere: System Owner, Business Process Owner, SME,
  Implementation Lead, Iteration (never Sprint as an entity), Backlog Item, Release.
- **A consulting firm still needs a home.** With the customer as tenant, "which consultants
  belong to which firm, and who may assign them to a customer" has no place in the
  specification's model. See the open questions.

## The methodology as data

`methodology/` holds the seed the application loads into a new project (format:
`methodology-format.md`): nine discovery areas with 79 questions, the 22 decisions those
answers lead to (each owned by a role and written into the Charter or the Blueprint), the
five project phases with their readiness checks, and the Definition of Done.

The questions are regrouped from my first draft into the nine areas DIS-01 names, extended
with the specification's minimum seed topics (DIS-02). **They, the decisions and the
readiness checks are my draft; the owner has not reviewed them.** Phase 5 and 6 of the first
draft (the install record, the first sprint) are no longer questions: they are the
installation checks (INS-03) and the Iteration Record.

The six record templates (DOC-01) will be added to `methodology/` as data in M2 and M6. The
state machines and approval rules are code.

## Milestones

The specification's, section 14. Each ends with its acceptance tests passing, not with
screens.

| | Milestone | Exit evidence | State |
|---|---|---|---|
| M0 | Inspect the platform: adapter inventory, decisions on stack, storage, sign-on, jobs | [m0-platform-inventory.md](m0-platform-inventory.md) | inventory done 2026-12-09; decisions A to E with the owner; sibling schemas not yet surveyed |
| M1 | Core foundations: installable application, identity and scopes, projects and roles, revisions, audit, My Work | AT-01, AT-04 | Phase 0 approved. Phase 1 written, awaiting approval: [design](skilliks-design.md), [tool surface](skilliks-mcp-tool-surface.md), [action manifest](skilliks-action-manifest.md), [build specs](build-specs/) |
| M2 | Discovery: questionnaire, decisions, Charter and Blueprint, application inventory, installation plan | AT-02, AT-03 | |
| M3 | Delivery: backlog, dependencies, iterations, evidence, approval gates, release records | AT-05 to AT-10, AT-20 | |
| M4 | Agents: coordinator and module assignments, a real inference adapter, policy, scoped tools | AT-11, AT-12, AT-22 | blocked on a model key for the development kernel |
| M5 | Continuity: package, staged import, the authority protocol, identity mapping | AT-14 to AT-19 | needs a second installation to hand over to |
| M6 | Operational readiness: knowledge and document exports, backup and restore, accessibility, benchmark, the full journey | AT-13, AT-21, the end-to-end demonstration | |

Done before the specification arrived: the repository, the validator, the development kernel
and the two builder plugins on the build host.

## Where the build stands (builder phases inside M1)

| Builder phase | What | State |
|---|---|---|
| 0 | Memory model, questions, slice order, kernel fit | approved 2026-12-09 |
| 1 | The entire schema (`db/`, 17 migrations, 90 tables, `tests/phase1/run.sh`), the tool surface, the action manifest, `maludb-os.json`, `os/expert.md`, build specs for slices 0 to 4 | approved 2026-12-09 |
| 2 | Sign-on, the shell, health, idempotent install (slice 0) | built, tested (`tests/phase2/run.sh`, 50 checks) and installed on the development kernel 2026-12-09; **awaits the owner's review of the running shell** |
| 3 | Slices 1 to 4 (M1), then 5 onward | |
| 4 | The two MCP servers and the kernel wiring | |

The kernel's installer already reads the draft registration: `app_install.php plan` on the
development kernel lists the 17 migrations, scope kind `none` and the expert with its tools,
and reports only what is not built yet. It would serve the application at
`skilliks.<domain>`, so `skilliks.skilliks.ai` on skilliks.ai.

**A deviation, stated:** the builder asks for a build spec for every planned slice before
Phase 1 closes. Specs exist for the five M1 slices (0 to 4). The specs for slices 5 to 15 are
written at the start of M2 and M3, against a shell and an exemplar that then exist; writing
them now would be writing them blind.

## Installed on the development kernel (2026-12-09)

`http://skilliks.skilliks.test`, at `/srv/apps/skilliks`, database `skilliks_skilliks`, kernel
application id 27, internal port 8100. Installed with the kernel's `app_install.php apply`, which
proved a real hand-off (landed) and its replay (refused). Registered: the web UI and the health
endpoint. Not yet: the MCP endpoints, the roles, the expert
([what the manifest holds back](build-specs/registration-held-back.md)).

Two things follow from the roles not being published yet (the kernel reads them through the
records MCP server's `app_roles` tool, which is builder Phase 4):

- **Nobody can be granted a role.** Only the kernel's super-admin can open the application today.
- So the smallest piece of Phase 4, a records MCP server that answers `app_roles` and nothing
  else, is pulled forward to the start of slice 1, where the first people other than the
  super-admin are needed.

To upgrade the installed copy: `sudo git -C /srv/apps/skilliks pull`, then the same `apply`.

## Open questions for the owner

0. **The admin grant (the owner, 2026-12-09: "edwardhonour@gmail.com gets the admin role").** Not
   made: the kernel's directory has one person, `admin@skilliks.test`, and no member with that
   address; and a role cannot be granted until the roles are published (above). The account
   Claude Code runs under is `edward.honour@gmail.com`, with a dot: which address is meant? A
   member is created in the kernel by its super-admin, not by this application.

The first five are decisions A to E of [the inventory](m0-platform-inventory.md), each with
my recommendation there. The owner said "please begin" on 2026-12-09 without answering them, so
[Phase 0](phase0-memory-model.md) proceeded on the recommendations; its approval settled A and B.

1. *(Settled, decision 15.)*
2. **The repository's name.** The default applications are fetched as `maludb-os-<key>`;
   this repository is `maluos-skilliks-ai`. Rename it, or teach first boot this one name?
3. *(C, D and E: settled, decision 19.)*
6. **Where does a consulting firm live in the model?** (Follows from decision 13.) Proposed:
   no firm entity in the MVP. The super-admin of skilliks.ai enrols a customer organization
   and assigns its first consultant, who invites the others.
7. **How does the customer's first person get an account on skilliks.ai?** Proposed: the
   consultant invites the System Owner by email, the kernel creates an external member, and
   nobody else at the customer is invited until the System Owner has signed in.
8. **The questionnaire, the decisions and the readiness checks in `methodology/`** await the
   owner's review.

