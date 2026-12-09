# Skilliks AI: MCP tool surface (Phase 1)

2026-12-09 · the read tools that answer every question of
[Phase 0](phase0-memory-model.md), section 3. Writes are never here: they are the actions of
[the action manifest](skilliks-action-manifest.md), which the kernel's actions server
executes.

Conventions (the contract's `mcp-and-api.md`): Python 3 and FastMCP, streamable HTTP at
`/mcp`, loopback, one systemd unit each. Every query runs with `app.member_id` set from the
verified bearer, so the `mcp_*` views decide the rows: a tool cannot return a project the
caller is not a member of, because the view has no such row for them (AT-01). Every list
tool takes `limit` (1 to 100, default 25) and `cursor`; results are JSON strings; every tool
is `readOnlyHint: true`.

Three callers, one key: a person's own `mcp_` token; an agent's run token, admitted to
exactly the tools the kernel's run-facts call names (fail closed if the kernel does not
answer); the kernel's own token, admitted to `app_roles` alone.

**Draft and approved.** A tool that reads versioned content returns the approved revision.
It returns a draft only when called with `include_drafts: true`, and then every draft is
labelled as one in the result (KNO-02, the `get_project_context` rule of the specification).

`Q` is the question number in Phase 0.

## Records server: `skilliks_records_mcp` (role `skilliks_records_ro`)

| Tool | Call it when | Q | Key params |
|---|---|---|---|
| `app_roles` | (the kernel) reading the roles and rights this application offers | | none |
| `my_work` | What is waiting for the caller: questions, decisions, reviews, tests, authorizations, blocked responsibilities, each with why it matters | 1 | `project?`, `kind?` |
| `find_organizations` | The customer organizations the caller belongs to. **Call before any action that needs an organization** | 2 | `q?` |
| `find_projects` | The caller's projects, with phase and where each is authoritative. **Call before any action that needs a project** | 2, 18 | `q?`, `organization?`, `phase?` |
| `get_project` | One project: phase, readiness checks met and unmet, the people and their roles, modules, the active iteration | 2, 3 | `project` |
| `get_project_context` | (agents) The approved Charter, Blueprint, decisions and module knowledge of a project in one read; labelled drafts only on request | 6, 7, 16 | `project`, `module?`, `include_drafts?` |
| `project_roles` | Who holds which role, for which module; who may accept or release for a module; live delegations | 3 | `project`, `module?`, `capability?` |
| `find_people` | People named in discovery, and whether each has an account. **Call before any action that names a person** | 3 | `project`, `q?` |
| `list_open_questions` | Unanswered discovery questions, by area; the required ones; the ones that block a decision | 4 | `project`, `area?`, `assigned_to?`, `required_only?` |
| `get_question` | One question with its answer history: who said it, the source, the confidence, the review | 4 | `question` |
| `find_decisions` | Decisions by status or owner; what is awaiting whom. **Call before any action that needs a decision** | 5 | `project`, `status?`, `owner?`, `area?` |
| `get_decision` | One decision: options, recommendation, rationale, the answers it rests on, its approvals | 5 | `decision`, `include_drafts?` |
| `get_charter` | The approved Charter, and what the draft changes | 6 | `project`, `include_drafts?` |
| `get_blueprint` | The approved architecture: components, environments, inference, retained systems, integrations | 7 | `project`, `include_drafts?` |
| `blueprint_drift` | Where what was observed differs from the approved design | 7 | `project`, `environment?` |
| `find_modules` | The selected applications: version selected and verified installed, owner, SME, agent, unresolved dependencies. **Call before any action that needs a module** | 8 | `project`, `state?` |
| `installation_status` | The installation plan and the checks actually recorded against it | 8 | `project`, `environment?` |
| `list_backlog` | The backlog in order: by module, status, priority, assignee, iteration; blocked and on whom. **Call before any action that needs an item** | 9, 15 | `project`, `module?`, `status?`, `priority?`, `iteration?`, `blocked?`, `q?` |
| `get_backlog_item` | One item in full: criteria, approach, impact, links, flags, estimates, candidate, evidence, approvals, release | 9, 10, 12 | `item` (id or key such as `PUR-14`) |
| `item_readiness` | Why an item cannot move to its next state: each guard and whether it is met | 10 | `item` |
| `find_iterations` | Iterations by state. **Call before any action that needs an iteration** | 11 | `project`, `state?` |
| `get_iteration` | One iteration: goal, original selection, every scope change with its reason and who agreed, review, retrospective | 11 | `iteration` |
| `evidence_for` | For an item's current candidate: each criterion's latest result, automated and human told apart; missing evidence | 12 | `item`, `candidate?` |
| `stale_approvals` | Approvals that no longer apply, and the change that made each stale | 13 | `project`, `subject?` |
| `find_releases` | Releases by state and environment. **Call before any action that needs a release** | 14 | `project`, `state?` |
| `get_release` | One release: the manifest, who authorized exactly which manifest, each attempt, production verification | 14 | `release` |
| `launch_readiness` | What is required for launch and not yet released and verified | 15 | `project`, `module?` |
| `get_module_guide` | A module's approved guide, by section, with the version it was verified against; stale sections marked | 16 | `module`, `section?`, `include_drafts?` |
| `agent_runs` | What agents did: the task, the inputs referred to, the policy, the state, the cost when known | 17 | `project`, `assignment?`, `state?` |
| `pending_proposals` | Agent proposals waiting for a person | 17 | `project`, `kind?` |
| `transfer_status` | Where a project is authoritative, the step its handoff is at, the last good step, safe retry guidance | 18 | `project` |
| `records_search` | Free-text search across the caller's projects when no other tool fits; read-only, guarded | any | `q`, `project?`, `kinds?` |

## Activity server: `skilliks_activity_mcp` (role `skilliks_activity_ro`)

Reads the tenant's MaluDB, where `activity_log` rows are shipped as episodes with
`"application": "skilliks"`, and `mcp_activity_*` views for the recent tail. Every episode
carries its `organization_id` and `project_id`; the server filters on the caller's
memberships before anything is returned.

| Tool | Call it when | Q | Key params |
|---|---|---|---|
| `record_history` | Who changed this record, when, and what it was before | 19 | `entity_type`, `entity` , `since?` |
| `first_mention` | When a requirement or topic was first discussed, and who raised it | 20 | `project`, `q` |
| `time_in_state` | How long an item waited in each state, and on whom | 21 | `item` or `project`, `state?` |
| `unseen_requests` | What a person has been asked for and has not opened | 22 | `project`, `member?` |
| `project_activity` | What happened in a project in a period, grouped by kind | 23 | `project`, `since`, `until?` |
| `proposal_outcomes` | Which agent proposals were accepted, edited or discarded, by agent and kind | 24 | `project`, `since?` |
| `refused_actions` | Attempts to act beyond a role: who, what, where | 25 | `project`, `since?` |
| `activity_search` | Free-text search of activity when no other tool fits; read-only, guarded | any | `q`, `project?`, `since?` |

## Resolvers

The kernel resolves a name in an utterance to an id through these (`{"rows": [...]}`):

| Param in an action | Resolver |
|---|---|
| `organization` | `find_organizations` |
| `project` | `find_projects` |
| `person` | `find_people` |
| `member` | `find_members` (the directory mirror) |
| `decision` | `find_decisions` |
| `module` | `find_modules` |
| `item` | `list_backlog` |
| `iteration` | `find_iterations` |
| `release` | `find_releases` |

## The specification's agent tool contract (section 8), mapped

| Contract tool | Here |
|---|---|
| `get_project_context` | records tool of the same name |
| `list_open_questions` | records tool of the same name |
| `get_backlog_item`, `list_backlog` | records tools of the same names |
| `propose_question`, `propose_decision`, `propose_backlog_item`, `propose_item_revision`, `propose_iteration_plan`, `propose_knowledge_update` | actions of the same names in the manifest; each writes an `agent_proposals` row and nothing else |
| `attach_evidence` | action `evidence_attach` |
| `request_review` | action `review_request` |
| `report_agent_progress` | action `agent_run_report` |

No tool and no action lets an agent approve, grant a permission, change an inference
boundary or authorize a release. Those actions are marked `human` in the manifest and their
endpoints refuse a run token before looking at anything else.
