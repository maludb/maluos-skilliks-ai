# Skilliks AI: the plan

Started 2026-12-09. Status: project set up, methodology drafted as data, the first decisions
taken (below), no application yet.
The owner said the six steps are "not all inclusive" and that more requirements follow; this
plan is written to be added to.

## What it is

A project management system for MaluOS that carries an implementation from the very beginning:
before there is a module list, before there is an installation, starting with who the
stakeholders are. It encodes our implementation methodology as an ordered set of phases. Each
phase has a survey that answers that phase's fundamental questions, and a phase is finished when
its exit criteria are met and signed off.

**Who uses it:** a consulting team, or a single consultant, starting a project for a small to
mid-sized company. Only consultants sign in. The client's people (project owner, department
heads, subject-matter experts, module owners) are recorded, interviewed and named as
approvers, but the consultant enters what they say.

## The methodology (the owner's steps, 2026-12-09)

| # | Phase | The survey settles | It produces |
|---|---|---|---|
| 1 | Project owner and stakeholders | who owns, sponsors, approves and must be heard | people |
| 2 | Network topology and inference | on-premises, cloud or hybrid; local or API inference; the machines | sites, nodes, existing systems |
| 3 | Business structure, experts and owners | departments, the expert in each, module owner candidates | departments, people |
| 4 | Project modules | the modules, each with an owner, scope and order | modules |
| 5 | Install the core application | what was installed where, and the proof it works | environments |
| 6 | Begin sprints | how delivery runs; the first sprint | sprints |

The phases live in `methodology/` as YAML, one file each (format: `methodology-format.md`).
The survey questions there are **my draft**, written from the owner's one-line description of
each step; the owner has not reviewed them.

## Principles

1. **The methodology is data.** Adding a phase or a question is an edit to `methodology/`, checked
   by `bin/skilliks validate`. The application renders whatever is there. The owner will add
   steps; that must not mean code.
2. **Answers become records.** A person named in phase 1 is the same person chosen as a module
   owner in phase 4. Surveys feed a registry (people, departments, sites, nodes, systems,
   modules) that later phases pick from instead of retyping.
3. **Phases are gates.** A phase has exit criteria and a named approver. A later phase may be
   opened early, but the project shows what it stands on that is not yet signed off.
4. **A project keeps the methodology version it started with.** Changing the methodology does
   not rewrite the questions of a project in flight; a project is moved forward deliberately.
5. **It must work before the client has anything.** Phase 5 installs the core application, so
   phases 1 to 4 cannot depend on the client's installation existing.

## Shape of the data (first sketch)

- `project`: the client, the engagement, the methodology version, its state.
- `phase_state`: per project and phase: not started, in progress, awaiting sign-off, signed
  off; who signed and when.
- `answer`: per project and question: the value, who gave it, when; history kept.
- Registry tables, one per record kind: `person` (with the roles they hold on the project),
  `department`, `site`, `node`, `system`, `module`, `environment`, `sprint`.
- `exit_check`: per project and exit criterion: met or not, by whom, with a note.

## Milestones

| | Milestone | State |
|---|---|---|
| 0 | Repository, methodology as data, validator, this plan | done 2026-12-09 |
| 1 | The owner's further requirements; data model, tenancy and the project export format | next |
| 2 | Application shell: projects, the phase board, surveys rendered and saved, the registry | |
| 3 | Gates: exit criteria, sign-off, a phase report the client can read | |
| 4 | Phase 5 hand-off: the topology answers drive the installers (`maluos-dbserver-setup`, office setup) | |
| 5 | Sprints, built here: backlog per module, sprint planning and review, status reports | |
| 5b | Move a project to the client's installation: export, import, continue there | |
| 6 | The AI features (decision 4) | |

## Decisions (the owner, 2026-12-09)

1. **It runs as a shared consultant system at skilliks.ai.** One hosted installation serves
   many consultants and consulting firms, each with many client projects.
2. **After phase 5 a project preferably moves to the client's hardware and continues there**,
   but a client may stay on skilliks.ai. So the same application must also run on a client's
   MaluOS installation, and a project must be movable whole.
3. **Sprints are built here.** `maludb-os-projects` is for the projects a client runs for its
   own customers; it is not the delivery tool for the implementation.
4. **The AI features**, all four candidates: an agent that conducts a survey as an interview
   and fills in the answers; drafting answers from documents the client supplies; checking exit
   criteria and pointing at gaps; proposing modules from phases 2 and 3. (The owner's answer was
   "agree with recommendations"; I had listed candidates, so I have read it as all four.)
5. **Only the consultant answers.** No guest access, no links sent to the client's people.
6. **The name is Skilliks AI.**

7. **skilliks.ai will be a MaluOS installation, but does not exist yet.** The owner installs a
   new MaluOS for it once there is a working version. Consultants are then signed in by its
   kernel, as on any installation; the application carries no accounts of its own. Until then
   the application is developed and proven on a development installation.
8. **Tenants are enrolled by hand** on skilliks.ai; no self-service sign-up for now.
9. **After the move everyone works on the client's installation**: the client's people sign in
   there alongside the consultant. Decision 5 (only the consultant answers) describes
   skilliks.ai, where the client's people have no sign-in.
10. **The repository is public.**

### What follows from them

- **Stack:** because the application must run on a client's MaluOS installation after phase 5
  (decision 2), it is built as a MaluOS application to the house contract: PHP, HTMX,
  PostgreSQL, `maludb-os-integration`. skilliks.ai is then one installation of it among many.
- **Tenancy:** on skilliks.ai a consulting firm (or a lone consultant) is a tenant; a project
  belongs to one tenant and a consultant sees only their tenant's projects. On a client's
  installation there is one tenant and, normally, one project.
- **A project is a portable unit:** project, methodology version, answers with history,
  registry, sign-offs and sprints export to one file and import into another installation,
  keeping ids. After the move the skilliks.ai copy is closed or read-only, never a second
  live copy.
- **Sign-off is recorded on skilliks.ai, performed on the client's installation:** on
  skilliks.ai the consultant records that the approver signed off, when, and how (a meeting, an
  email), since the approver does not sign in. After the move the approver signs off in person.
- **People become users at the move:** the registry's people (project owner, module owners,
  experts) are matched to the client installation's directory on import, and their project
  roles decide what each may do: a module owner accepts their module's sprint work, the
  approver signs off phases.

## Open questions for the owner

None at present. The survey questions in `methodology/` still await the owner's review.
