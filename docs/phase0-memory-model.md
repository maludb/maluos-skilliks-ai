# Phase 0: what the application remembers

The first deliverable of the `htmx-php-builder` build order: the memory model, the questions
the application exists to answer, the order the features are built in, and how it sits in
the kernel. It restates nothing from [the specification](maluos-implementation-manager.md);
it fixes the choices the specification leaves to the build. **It needs the owner's approval
before Phase 1 (the full schema) starts.**

The owner said "please begin" (2026-12-09) with decisions A to E of
[the inventory](m0-platform-inventory.md) unanswered. I have proceeded on my recommendations
there and marked each use below as *assumed*. Approving this document approves them.

## 1. How it sits in the kernel

| | Choice | Why |
|---|---|---|
| Kind | An OS application, never standalone | Decision 7: the kernel signs people in everywhere |
| Catalog key | `implementation` *(assumed, decision B)* | Path `/srv/apps/implementation`, host `implementation.<domain>`, database roles `implementation_rw`, `_records_ro`, `_activity_ro` |
| Display name | Skilliks AI on skilliks.ai; Implementation Manager elsewhere | One setting, not two codebases |
| Scope kind | `none` *(assumed, decision A)* | A kernel scope is a site or department of one business. A customer organization is neither |
| Mode | `consultant` or `customer`, one setting chosen at installation (specification 2.1) | Same schema and code; consultant mode allows many organizations and is the only side that can start a handoff |

### Two layers of roles

The specification needs roles per project and per module, with delegation (IAM-02). The
kernel grants roles per application. These are different things and both are kept, as
Projects already does with `project_team` beside its kernel roles
(`maludb-os-projects/db/006_projects.sql`) and Spaces with `space_members`. So decision A is
the house pattern, not an exception to it, which is a correction to how I framed it in the
inventory.

**Kernel roles** (published by `app_roles`, granted by the super-admin, say who may use the
application at all):

| Role | Capability | Gives |
|---|---|---|
| `participant` | write | Work in the projects one is a member of. Every customer person and consultant holds it |
| `consultant` | write | Also: create a project in an organization one is assigned to, maintain catalog entries |
| `implementation_admin` | admin | Also: enrol an organization and assign its first consultant (decision 8), operate handoffs, see installation health. **Sees no project's content without a membership**, and can approve nothing by this role (IAM-03) |

**Project roles** (the application's own `membership` rows, the security boundary of every
query): System Owner, Process Owner, SME, Implementation Lead, Solution Architect, Engineer,
Operator, Business User, each optionally limited to one module, with the capabilities of the
table under IAM-02. An agent is a principal with tool scopes and never holds one. A
`delegation` row lends one capability from one person to another for a period.

No row is readable without a membership in its organization: that rule is one function,
called by every query, the MCP views and the exports, and it is what AT-01 tests.

## 2. The memory model

Every project-owned row carries `organization_id` and `project_id`, a bigint key (the house
convention) **and a UUID**, because a handoff must keep identity across installations
(XFR-01) and a bigint from one installation means nothing on another. Anything that can be
approved is stored as immutable revisions; an approval points at one revision and is never a
boolean on the record (APR-01, invariant 4).

| Group | It remembers | Built in |
|---|---|---|
| **Who** | organizations; projects with phase, mode and authority generation; the kernel's members (mirror); memberships; delegations | M1 |
| **Proof** | content revisions; approvals with their type, outcome and conditions; review requests; the audit trail (`activity_log` plus the append-only approval history) | M1 |
| **Attention** | notifications (the My Work inbox); the outbox | M1 |
| **Discovery** | the questionnaire version a project started with; answers as revisions with responder, source and confidence; decisions with options, recommendation and owner | M2 |
| **The two records** | the Charter; the Blueprint with its components, environments, inference policy, retained systems and integrations; observations kept apart from the approved design | M2 |
| **Applications** | catalog entries with provenance; a project's modules with owner, SME and agent assignment; the installation plan and the checks actually run | M2 |
| **Work** | backlog items with acceptance criteria, order, flags and dependencies; iterations with their original selection and every scope change | M3 |
| **Evidence** | test runs per criterion and candidate version; the project's Definition of Done and each item's checks against it | M3 |
| **Releases** | the immutable manifest; authorization; each attempt; production verification | M3 |
| **Agents** | assignments, inference policies, runs with their policy snapshot, tool attempts, cost | M4 |
| **Handoff** | transfers, package manifests, identity mappings, the instance's keypair and its paired peers | M5 |
| **Knowledge** | the guide per module, as draft and approved revisions; conversations and attachments | M6 (attachments from M2) |

What it deliberately does not remember: code (it keeps references and digests, invariant 6),
credentials (it keeps where they are held), and anything about employment, books or tickets
that HR, the ledger or Help Desk own.

## 3. The questions it exists to answer

A feature is a packaged answer to one of these. Each becomes a tool on an MCP server in
Phase 1; a question with no tool is unfinished design.

**From the record (PostgreSQL)**

1. What is waiting for me: to answer, decide, review, test or authorize? *(My Work)*
2. Which projects am I part of, and what phase is each in?
3. Who holds which role on this project, and who may accept or release for this module?
4. Which discovery questions are unanswered, and which required ones block a decision?
5. Which decisions are awaiting whom, and what did we decide about X, on which answers?
6. What does the approved Charter say, and what changed since the version that was approved?
7. What is the approved architecture, and where does what was observed differ from it?
8. Which applications were selected, which are verified installed, and who owns each?
9. What is in the backlog, in order, for this module, and what is blocked and on whom?
10. Why is this item not ready, and what does it still need to reach its next state?
11. What is in the current iteration, what changed after it started, and at whose decision?
12. Which acceptance criteria have a passing test for the current candidate, and which only a
    claim?
13. Which approvals went stale, and because of which change?
14. What is in this release, who authorized exactly which manifest, and was it verified in
    production?
15. What is required for launch and not yet released and verified?
16. What does the approved guide say about this workflow, and against which version was it
    checked?
17. What did the agents do, on what inputs, under which policy, and at what cost?
18. Where is this project authoritative now, and what state is its handoff in?

**From activity (MaluDB)**

19. Who changed this, when, and what was it before?
20. When did we first discuss this requirement, and who raised it?
21. How long did this item wait in business review, and on whom?
22. What has this person been asked for and not yet looked at?
23. What happened in this project last week?
24. Which agent proposals were accepted, edited or discarded?
25. Has anyone tried to act beyond their role, and where?

## 4. The order of building

Vertical slices, each ending in the specification's acceptance tests. Slice 1 is the
exemplar the others are copied from.

| # | Slice | Milestone | Proves |
|---|---|---|---|
| 0 | Sign-on, shell, My Work (empty), health, idempotent install | M1 | AT-04 |
| 1 | Organizations and enrolment (**exemplar**) | M1 | AT-01 |
| 2 | Projects, memberships, delegation, phase changes | M1 | AT-01 |
| 3 | Revisions, approvals and review requests, proven on a project's Definition of Done | M1 | the approval rules, before anything depends on them |
| 4 | The My Work inbox and notifications | M1 | |
| 5 | Discovery: the questionnaire and answers | M2 | AT-02 |
| 6 | Decisions | M2 | AT-02 |
| 7 | The Charter | M2 | |
| 8 | The Blueprint: architecture, inference policy, observations | M2 | AT-03 |
| 9 | Applications, owners and agent assignments | M2 | AT-03 |
| 10 | The installation plan and its recorded checks | M2 | |
| 11 | Backlog: capture, refine, order, the state machine | M3 | AT-05 |
| 12 | Dependencies, flags, duplicates and splits | M3 | |
| 13 | Iterations | M3 | AT-06, AT-20 |
| 14 | Test evidence and the Definition of Done checks | M3 | AT-07 |
| 15 | Releases | M3 | AT-08, AT-09, AT-10 |
| 16 on | Agents (M4), handoff (M5), knowledge and exports (M6) | | |

Slice 3 comes early on purpose. Version-bound approval is the rule the whole product leans
on, and it is cheapest to get right on the smallest thing that can be approved.

## 5. Found while surveying the siblings

The six sibling schemas were read on 2026-12-09 (shallow clones; the full table-by-table
provenance is Phase 1's work).

- **Kernel-contract tables** are copied from the references as in every sibling: `members`,
  `department_members`, `sso_nonces`, `member_sessions`, `directory_sync_state`,
  `activity_log`, `activity_ingest_state`, `mcp_access_tokens`, and the three roles tables.
- **Reused:** `attachments` (the ledger's, with Spaces' agreed `record_uuid`),
  `notifications`, `notification_prefs`, `notification_outbox`, `agent_dispatches`, `notes`.
- **A question for the owner, in Phase 1:** Projects already has `projects`, `project_team`,
  `sprints` and `issues`. Decision 3 says iterations are built here, and the shared-schema
  rule says a concept a sibling already has takes the sibling's table. An iteration here is
  recognisably a sprint (goal, dates, state, selection, scope events) but an implementation
  backlog item carries criteria, evidence and three separate approvals that an issue does
  not. My proposal: `iterations` reuses the shape of `sprints` under the specification's
  name with columns appended, `iteration_scope_events` likewise, and `backlog_items` is new.
  A renamed table is not what the rule allows as written, so this needs the owner's word.
- **Help Desk's `organizations`** is support's view of a customer's company and is its own
  data. Ours is the tenant boundary; it is a new table with the same name, which the rule
  discourages. Alternative name: `customer_organizations`.
