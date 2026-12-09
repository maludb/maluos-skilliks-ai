# Skilliks AI: the plan

Started 2026-12-09. Status: project set up, methodology drafted as data, no application yet.
The owner said the six steps are "not all inclusive" and that more requirements follow; this
plan is written to be added to.

## What it is

A project management system for MaluOS that carries an implementation from the very beginning:
before there is a module list, before there is an installation, starting with who the
stakeholders are. It encodes our implementation methodology as an ordered set of phases. Each
phase has a survey that answers that phase's fundamental questions, and a phase is finished when
its exit criteria are met and signed off.

**Who uses it:** a consulting team, or a single consultant, starting a project for a small to
mid-sized company. The client's people (project owner, department heads, subject-matter
experts, module owners) take part: they answer, review and sign off.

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
| 1 | The owner's further requirements and the decisions below; data model | next |
| 2 | Application shell: projects, the phase board, surveys rendered and saved, the registry | |
| 3 | Gates: exit criteria, sign-off, a phase report the client can read | |
| 4 | Phase 5 hand-off: the topology answers drive the installers (`maluos-dbserver-setup`, office setup) | |
| 5 | Sprints: backlog per module, sprint planning and review, status reports | |
| 6 | The "AI" of the name: see question 4 | |

## Open questions for the owner

1. **Where does it run?** Phase 5 installs the client's core application, so the tool lives on
   the consulting side for phases 1 to 4. Either (a) an application on the consulting firm's own
   MaluOS (the house contract: PHP, HTMX, PostgreSQL, signed in by the kernel), or (b) a
   stand-alone program a single consultant can run on a laptop with no estate.
   *Recommendation:* (a)'s stack with its own sign-in as a fallback, so one code base serves
   both; a single consultant is in the stated audience and may have no estate.
2. **What happens to a project after phase 5?** Does it stay on the consultant's side, or does
   the project (registry, answers, modules) move into the client's new installation?
3. **Sprints and the Projects application.** `maludb-os-projects` already exists. Does phase 6
   run sprints here, or hand the modules to Projects and link to it?
   *Recommendation:* decide after seeing what Projects covers; do not build sprints twice.
4. **What does "AI" mean here?** Candidates: an agent that conducts the survey as an interview
   and fills in the answers; drafting answers from documents the client supplies; checking
   exit criteria and pointing at gaps; proposing modules from phases 2 and 3.
5. **Who answers?** Only the consultant, typing during a meeting, or also the client's people
   through a link sent to them (which needs guest access)?
6. **The name.** "Skilliks AI" is my reading of the repository name; correct the spelling and
   capitals if they differ.
7. **Visibility.** The repository was created private. The sibling repositories are mostly
   public; say if this one should be.
