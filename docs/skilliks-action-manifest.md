# Skilliks AI: action manifest (Phase 1)

2026-12-09 · **for the owner's checkpoint.**

The registry the command bar (through the kernel's chat endpoint), the kernel's actions
server and the screens resolve against. A screen or action missing here cannot be reached by
voice or by an agent. Pairs with `db/` and
[the tool surface](skilliks-mcp-tool-surface.md). Built into `mcp/action_registry.json` by
`bin/build_action_registry.php`; an action whose file does not exist yet is registered but
not exposed.

## Conventions

### Screens
- **Ids** are kebab-case: `{entity}-list`, `{entity}-add`, `{entity}-view`, `{entity}-edit`,
  plus named screens.
- **Everything inside a project lives under `/p/{project}/`**, where `{project}` is the
  project key (`ACME`). The controller resolves the key within the caller's memberships, so
  a key of another customer's project is "not found", never "forbidden" (API-03).
- **Navigation** inside a project is the specification's (UX-02): Overview; Discovery and
  Blueprint; Backlog; Iterations; Validation and Releases; Applications and Agents;
  Knowledge. My Work is the landing page and spans projects.
- Every screen partial stamps `data-screen`, `data-entity`, `data-record-id` and
  `data-project` on `#page-content`, so "this item" and "approve that" resolve against the
  page the person is on.
- No modal anywhere but the record picker. Board movement is a transition action with its
  guards; a list and keyboard controls do the same (UX-03, NFR-06).

### Actions
- **Name** `{entity}_{verb}`; the **log event** `{entity}.{verb}` is what the handler writes
  with `log_activity()`.
- **Endpoints** are POST with `require_post()`, `verify_csrf()` (or the relayed action
  token), the capability check, `log_activity()`, and the outbox event in the same
  transaction. Handlers answer through `emit_action_status()`.
- **Every edit carries `lock_version`** (or `expected_revision` for versioned content); a
  stale one is refused with the current version (API-02). Every mutation accepts
  `idempotency_key`.
- **Tables are read by `bin/build_action_registry.php`:** a line `Screens:` or `Actions:` opens each table, one screen or
  action per row, the file as an absolute path under `html/`. Run it after every edit here; it reports what it cannot read.
- **Params:** **bold** = required; `[]` = repeated; parentheses = a hint (no comma inside). A param named for a record (`project`,
  `item`, `decision`, `module`, `iteration`, `release`, `person`, `member`, `organization`)
  accepts an id, a key or a name, resolved through the resolver in the tool surface.
- **Who** is the project capability the endpoint checks with `skilliks_can()` (db/006), or a
  kernel right in *italics*.
  **`human`** after it means the endpoint refuses an agent's run token before anything
  else: no agent approves, grants, changes a data boundary or authorizes a release
  (IAM-04).
- **Undo** is the inverse `undo_last` applies; — means it cannot be undone. Nothing that
  writes an approval, a revision or a status event can be undone: it is corrected by a new
  one.
- **Confirm (✔)** = the command bar asks first.
- **Agent approval** = the kernel category that pauses the action when an agent performs
  it (`other`, `deletion`). An agent's ordinary route is a `propose_*` action, which pauses
  nothing because it changes nothing.
- A transition action answers with what is missing when a guard is not met:
  `{"status":"error","message":"PUR-14 cannot be Ready: no acceptance criteria; no process owner."}`

## My Work and the installation

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `my-work` | `/` | what is waiting for them across projects: questions, decisions, reviews, tests, authorizations, blocked responsibilities, upcoming iteration and release activity, each with why it matters |
| `notification-list` | `/notifications` | their inbox |
| `organization-list` | `/organizations` | the customer organizations they belong to |
| `organization-add` | `/organizations/new` | to enrol a customer organization |
| `organization-view` | `/organizations/{organization}` | an organization: its projects and its people |
| `project-add` | `/organizations/{organization}/projects/new` | to start a project |
| `settings` | `/settings` | the installation's settings: mode, name, defaults |
| `tokens` | `/settings/tokens` | their own access tokens for the two MCP servers |
| `health` | `/settings/health` | migrations, queues, failed tasks |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `organization_enrol` | `/organizations/save.php` | **name**, legal_name, **slug**, **first_consultant** (member) | — | | | `organization.enrol` | *organization.enrol*, human |
| `organization_update` | `/organizations/save.php` | **organization**, name, legal_name, status, retention_note | restore prior | | other | `organization.update` | organization manager |
| `organization_member_add` | `/organizations/members/save.php` | **organization**, **member**, **kind** (customer or consultant), can_manage | remove | | | `organization_member.add` | organization manager, human |
| `organization_member_remove` | `/organizations/members/remove.php` | **organization**, **member** | — | ✔ | | `organization_member.remove` | organization manager, human |
| `notification_read` | `/notifications/read.php` | notification or all | mark unread | | | `notification.read` | own |
| `settings_save` | `/settings/save.php` | mode, display_name, timezone, iteration_length_days, attachment_max_bytes | restore prior | | | `settings.save` | *installation.admin*, human |
| `token_mint` | `/settings/tokens/mint.php` | **label** | revoke it | | | `mcp_token.mint` | own |
| `token_revoke` | `/settings/tokens/revoke.php` | **token** | — | ✔ | | `mcp_token.revoke` | own |

## Project, people and authority

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `project-view` | `/p/{project}` | the Overview: phase, readiness checks, what is waiting on whom, the active iteration, launch readiness |
| `project-edit` | `/p/{project}/edit` | to change the project's name, cadence or timezone |
| `project-people` | `/p/{project}/people` | who holds which role, for which module; delegations; people named but not yet invited |
| `membership-add` | `/p/{project}/people/new` | to give someone a role on the project |
| `delegation-add` | `/p/{project}/delegations/new` | to lend one of their capabilities for a period |
| `project-phase` | `/p/{project}/phase` | to move the project to its next phase, seeing each readiness check |
| `project-activity` | `/p/{project}/activity` | what happened in the project, or the history of one record |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `project_create` | `/projects/save.php` | **organization**, **project_key**, **name**, summary, iteration_length_days, timezone | — | | | `project.create` | *project.create*, human |
| `project_update` | `/projects/save.php` | **project**, name, summary, iteration_length_days, timezone | restore prior | | other | `project.update` | project.manage |
| `project_phase_change` | `/projects/phase.php` | **project**, **to_phase**, reason | — | ✔ | | `project.phase_change` | project.manage, human |
| `membership_add` | `/people/save.php` | **project**, **member**, **project_role**, module | revoke | | | `membership.add` | membership.manage, human |
| `membership_revoke` | `/people/revoke.php` | **project**, **membership** | — | ✔ | | `membership.revoke` | membership.manage, human |
| `ownership_transfer` | `/people/transfer.php` | **project**, **to_member** | — | ✔ | | `ownership.transfer` | system owner, human |
| `delegation_grant` | `/delegations/save.php` | **project**, **recipient** (member), **capability**, module, limits, starts_at, expires_at | revoke | | | `delegation.grant` | delegation.grant, human |
| `delegation_revoke` | `/delegations/revoke.php` | **delegation** | — | | | `delegation.revoke` | the grantor or system owner, human |
| `person_save` | `/people/person.php` | **project**, person, **name**, job_title, email, side, stake, concern | restore prior | | | `person.save` | discovery.answer |
| `person_invite` | `/people/invite.php` | **person**, **project_role**, module | — | ✔ | | `person.invite` | membership.manage, human |

## Reviews and approvals (shared by every approvable record)

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `review-view` | `/p/{project}/reviews/{review}` | to see what they are asked to decide: the exact revision, what changed since the last approved one, the evidence, and why it matters |
| `approval-history` | `/p/{project}/approvals` | the approval history of the project or of one record, with stale approvals marked |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `review_request` | `/reviews/request.php` | **subject_type**, **subject**, **approval_type**, requested_of or requested_role, module, **why**, due_on | withdraw | | | `review.request` | project.comment |
| `review_withdraw` | `/reviews/withdraw.php` | **review** | — | | | `review.withdraw` | the requester |
| `approval_record` | `/approvals/save.php` | **subject_type**, **subject**, **approval_type**, **revision** (the one shown), **outcome** (approved or rejected or changes_requested), comment, conditions[] | — | ✔ | | `approval.record` | the capability of the approval type, human |
| `condition_complete` | `/approvals/condition.php` | **condition**, **evidence** | — | | | `approval_condition.complete` | the approver or the implementation lead, human; recorded as the verifier |

`approval_record` is the only way an approval is written. It checks the capability at that
moment (APR-02), refuses a revision that is no longer current, and binds the approval to the
revision id and digest it was shown.

## Discovery and Blueprint

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `discovery` | `/p/{project}/discovery` | the questionnaire by area: progress, what is unanswered, what is required |
| `discovery-area` | `/p/{project}/discovery/{area}` | to answer one area's questions and see the decisions they lead to |
| `question-view` | `/p/{project}/questions/{question}` | one question's answer history, sources and review |
| `decision-list` | `/p/{project}/decisions` | decisions by status, and what awaits whom |
| `decision-view` | `/p/{project}/decisions/{decision}` | one decision: options, recommendation, the answers it rests on, its approvals |
| `decision-edit` | `/p/{project}/decisions/{decision}/edit` | to draft or revise a decision |
| `charter-view` | `/p/{project}/charter` | the Charter: the approved version and the draft, with what differs |
| `charter-edit` | `/p/{project}/charter/edit` | to revise the Charter |
| `blueprint-view` | `/p/{project}/blueprint` | the Blueprint: architecture, environments, inference, retained systems, planned beside observed |
| `component-add` | `/p/{project}/blueprint/components/new` | to add a machine to the design |
| `component-edit` | `/p/{project}/blueprint/components/{component}/edit` | to change a machine |
| `environment-add` | `/p/{project}/blueprint/environments/new` | to add an environment |
| `environment-edit` | `/p/{project}/blueprint/environments/{environment}/edit` | to change an environment |
| `system-add` | `/p/{project}/blueprint/systems/new` | to add a retained system |
| `system-edit` | `/p/{project}/blueprint/systems/{system}/edit` | to change a retained system |
| `integration-add` | `/p/{project}/blueprint/integrations/new` | to describe an exchange with a retained system |
| `integration-edit` | `/p/{project}/blueprint/integrations/{integration}/edit` | to change an exchange with a retained system |
| `observation-add` | `/p/{project}/blueprint/observations/new` | to record what was seen in an environment |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `answer_save` | `/discovery/answer.php` | **question**, **value**, responder (person), source, source_note, confidence, assumptions | prior answer becomes current | | other | `answer.save` | discovery.answer |
| `answer_not_applicable` | `/discovery/na.php` | **question**, **reason** | prior answer becomes current | | | `answer.not_applicable` | discovery.review, human |
| `answer_review` | `/discovery/review.php` | **question**, note, conflicts_with[] | — | | | `answer.review` | discovery.review, human |
| `question_assign` | `/discovery/assign.php` | **question**, **member** | restore prior | | | `question.assign` | discovery.review |
| `question_add` | `/discovery/question.php` | **project**, **area**, **prompt**, **type**, required, options | retire it | | | `question.add` | discovery.review, human |
| `propose_question` | `/proposals/question.php` | **project**, **area**, **prompt**, **type**, why | withdraw | | | `proposal.create` | agent |
| `decision_save` | `/decisions/save.php` | **project**, decision, **question**, context, options[], recommendation, rationale, owner_role, depends_on[] | — (a new revision) | | | `decision.revise` | discovery.review or architecture.draft |
| `decision_submit` | `/decisions/submit.php` | **decision** | — | | | `decision.submit` | discovery.review |
| `propose_decision` | `/proposals/decision.php` | **project**, decision, **options[]**, **recommendation**, sources[] | withdraw | | | `proposal.create` | agent |
| `charter_save` | `/charter/save.php` | **project**, **expected_revision**, business_goal, success_measures, initial_scope, deferred_scope, roles, decision_authority, constraints, working_agreement, quality_agreement, hosting_and_operations, change_note | — (a new revision) | | | `charter.revise` | discovery.review |
| `charter_generate` | `/charter/generate.php` | **project** | — | | | `charter.generate` | discovery.review |
| `blueprint_propose` | `/blueprint/propose.php` | **project**, change_note | — (a new revision) | | | `blueprint.propose` | architecture.draft |
| `component_save` | `/blueprint/components/save.php` | **project**, component, **name**, **role**, **placement**, environment, site, provider, ready_by, expected, notes | restore prior | | other | `component.save` | architecture.draft |
| `environment_save` | `/blueprint/environments/save.php` | **project**, environment, **name**, **kind**, address, deployment_method, is_management_workspace | restore prior | | other | `environment.save` | architecture.draft |
| `system_save` | `/blueprint/systems/save.php` | **project**, system, **name**, **fate**, vendor, owner (person), notes | restore prior | | other | `system.save` | architecture.draft |
| `integration_save` | `/blueprint/integrations/save.php` | **project**, integration, **system**, **data_category**, **authority**, **direction**, module, method, timing, reconciliation, failure_policy, monitoring | restore prior | | other | `integration.save` | architecture.draft |
| `component_delete` | `/blueprint/components/delete.php` | **component** | — | ✔ | deletion | `component.delete` | architecture.draft |
| `environment_delete` | `/blueprint/environments/delete.php` | **environment** | — | ✔ | deletion | `environment.delete` | architecture.draft |
| `system_delete` | `/blueprint/systems/delete.php` | **system** | — | ✔ | deletion | `system.delete` | architecture.draft |
| `integration_delete` | `/blueprint/integrations/delete.php` | **integration** | — | ✔ | deletion | `integration.delete` | architecture.draft |
| `observation_record` | `/blueprint/observations/save.php` | **project**, **subject**, **observed**, environment, component, method, source | — | | | `observation.record` | observation.record |

The Charter, a decision, an architecture revision and an inference boundary are approved
with `approval_record`. `charter_generate` drafts a revision from confirmed answers and
approved decisions and records the sources; conflicting answers are listed, never chosen
between (DIS-04).

## Applications and Agents

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `module-list` | `/p/{project}/modules` | the selected applications: version, owner, SME, agent, selected or verified installed, unresolved dependencies |
| `module-add` | `/p/{project}/modules/new` | to select an application |
| `module-edit` | `/p/{project}/modules/{module}/edit` | to change a module's owner, SME or scope |
| `module-view` | `/p/{project}/modules/{module}` | one module: its people, agent, backlog and guide |
| `catalog-list` | `/catalog` | the library of applications, each entry labelled with where it came from |
| `catalog-add` | `/catalog/new` | to add an application to the library |
| `catalog-edit` | `/catalog/{entry}/edit` | to change a library entry |
| `plan-view` | `/p/{project}/installation` | the installation plan, its blockers, and the checks recorded against it |
| `check-add` | `/p/{project}/installation/checks/new` | to record an installation check |
| `agent-list` | `/p/{project}/agents` | the coordinator and module agents: tools, escalation human, recent runs and cost |
| `agent-edit` | `/p/{project}/agents/{assignment}/edit` | to change an agent's tools or escalation human |
| `inference-view` | `/p/{project}/inference` | the inference policy: permitted data, providers, spend, outages |
| `inference-edit` | `/p/{project}/inference/edit` | to revise the inference policy |
| `run-view` | `/p/{project}/runs/{run}` | one agent run: what it read, under which policy, what it called, what it proposed |
| `proposal-list` | `/p/{project}/proposals` | what agents have proposed and nobody has yet decided |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `catalog_save` | `/catalog/save.php` | entry, **catalog_key**, **name**, version, depends_on[], **provenance** | restore prior | | | `catalog.save` | *catalog.write*, human |
| `module_save` | `/modules/save.php` | **project**, module, **name**, catalog_entry, selected_version, process_owner (person), sme (person), scope, out_of_scope | restore prior | | other | `module.save` | architecture.draft |
| `module_drop` | `/modules/drop.php` | **module**, reason | reselect | ✔ | other | `module.drop` | architecture.draft |
| `plan_generate` | `/installation/generate.php` | **project**, **environment** | — (a new revision) | | | `installation_plan.generate` | architecture.draft |
| `check_record` | `/installation/check.php` | **plan**, **check_key**, **outcome**, versions, detail, module | — | | | `installation_check.record` | observation.record |
| `agent_assign` | `/agents/save.php` | **project**, assignment, module, **agent_name**, tool_scopes[], **escalation** (member) | restore prior | | | `agent.assign` | agent.assign, human |
| `inference_policy_save` | `/inference/save.php` | **project**, **expected_revision**, mode, permitted_categories[], providers[], monthly_limit, escalation_conditions, outage_behaviour, change_note | — (a new revision) | | | `inference_policy.revise` | inference.policy, human |
| `agent_run_submit` | `/runs/submit.php` | **assignment**, **task**, subject | cancel | | | `agent_run.submit` | project.comment |
| `agent_run_cancel` | `/runs/cancel.php` | **run** | — | | | `agent_run.cancel` | the requester or implementation lead |
| `agent_run_report` | `/runs/report.php` | **run**, state, usage, error | — | | | `agent_run.report` | agent (its own run) |
| `proposal_accept` | `/proposals/accept.php` | **proposal**, edits (the proposal's fields as the person changed them) | — | | | `proposal.accept` | the capability the proposed change needs, human |
| `proposal_discard` | `/proposals/discard.php` | **proposal**, reason | — | | | `proposal.discard` | the same, human |

## Backlog

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `item-list` | `/p/{project}/backlog` | the backlog in order, filtered by module, assignee, priority, status, blocker, iteration |
| `item-board` | `/p/{project}/backlog/board` | the same items as a board by status |
| `item-add` | `/p/{project}/backlog/new` | to report a need: a description is enough |
| `item-view` | `/p/{project}/backlog/{item}` | one item with its context panel: origin discussion, links, agent suggestions, approvals, evidence |
| `item-edit` | `/p/{project}/backlog/{item}/edit` | to refine an item |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `item_capture` | `/backlog/capture.php` | **project**, **description**, title, modules[] | reject it | | | `item.capture` | project.comment |
| `propose_backlog_item` | `/proposals/item.php` | **project**, **description**, title, type, modules[], criteria[], conversation | withdraw | | | `proposal.create` | agent |
| `item_refine` | `/backlog/save.php` | **item**, title, item_type, business_need, process_owner, sme, existing_capability, proposed_approach, approach_kind, impact, change_category, modules[], criteria[] | — (a new revision when versioned content changes) | | | `item.refine` | backlog.write |
| `propose_item_revision` | `/proposals/item-revision.php` | **item**, **expected_revision**, title, business_need, existing_capability, proposed_approach, impact, criteria[] | withdraw | | | `proposal.create` | agent |
| `item_estimate` | `/backlog/estimate.php` | **item**, **amount**, **unit**, uncertainty | — | | | `item.estimate` | backlog.assess |
| `item_prioritize` | `/backlog/priority.php` | **item**, **priority** | restore prior | | | `item.prioritize` | backlog.order, human |
| `item_rank` | `/backlog/rank.php` | **item**, before or after | restore prior | | | `item.rank` | backlog.order, human |
| `item_link` | `/backlog/link.php` | **item**, **to** (item), **kind**, planned | remove | | | `item.link` | backlog.write |
| `item_unlink` | `/backlog/unlink.php` | **link** | relink | | | `item.unlink` | backlog.write |
| `item_flag` | `/backlog/flag.php` | **item**, **flag** (blocked or deferred), **reason**, **responsible** (member), **next_action** | clear | | | `item.flag` | backlog.write |
| `item_unflag` | `/backlog/unflag.php` | **item**, **flag**, note | — | | | `item.unflag` | backlog.write |
| `item_split` | `/backlog/split.php` | **item**, **parts[]** (title and description) | — | | | `item.split` | backlog.write |
| `item_dispose` | `/backlog/dispose.php` | **item**, **disposition** (rejected or duplicate), **reason**, canonical (item) | reopen | ✔ | other | `item.dispose` | backlog.order, human |
| `item_assess` | `/backlog/transition/assess.php` | **item** | — | | | `item.transition` | backlog.assess, human |
| `item_make_ready` | `/backlog/transition/make-ready.php` | **item** | — | | | `item.transition` | backlog.assess |
| `item_start` | `/backlog/transition/start.php` | **item**, **delivery_owner** (member), urgent, reason | — | | | `item.transition` | iteration.manage, human |
| `item_to_review` | `/backlog/transition/to-review.php` | **item** | — | | | `item.transition` | readiness.attest, human |
| `item_return` | `/backlog/transition/return.php` | **item**, **reason**, to (in_progress or ready or assessed) | — | | | `item.transition` | the reviewer, or backlog.assess |
| `item_ready_for_release` | `/backlog/transition/ready-for-release.php` | **item** | — | | | `item.transition` | backlog.assess |

`item_to_review` needs a technical readiness approval of the current candidate.
`item_ready_for_release` needs the business acceptance of the current revision and candidate
and every Definition of Done check met. `released_verified` has no action: it is set by
`release_verify` when production verification of the release succeeds (REL-04). An agent's
reprioritization is a proposal; the order does not move until a person runs `item_rank`
(AT-06).

## Iterations

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `iteration-list` | `/p/{project}/iterations` | past, active and planned iterations |
| `iteration-add` | `/p/{project}/iterations/new` | to plan an iteration: goal, dates, lead, capacity |
| `iteration-edit` | `/p/{project}/iterations/{iteration}/edit` | to change an iteration's plan |
| `iteration-view` | `/p/{project}/iterations/{iteration}` | one iteration: goal, the original selection, scope changes, progress by business outcome, the acceptance queue, aging blockers |
| `iteration-review` | `/p/{project}/iterations/{iteration}/review` | to record the review and the retrospective, and close |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `iteration_save` | `/iterations/save.php` | **project**, iteration, **name**, goal, start_date, end_date, lead (member), capacity_notes, delivery_plan | restore prior | | | `iteration.save` | iteration.manage |
| `propose_iteration_plan` | `/proposals/iteration.php` | **iteration**, goal, items[] | withdraw | | | `proposal.create` | agent |
| `iteration_select` | `/iterations/select.php` | **iteration**, **items[]** | remove them | | | `iteration.select` | iteration.manage, human |
| `iteration_start` | `/iterations/start.php` | **iteration** | — | ✔ | | `iteration.start` | iteration.manage, human |
| `iteration_scope_add` | `/iterations/scope.php` | **iteration**, **item**, **reason**, displaced (item) | — | ✔ | | `iteration.scope_add` | scope.authorize, human |
| `iteration_scope_remove` | `/iterations/scope.php` | **iteration**, **item**, **reason** | — | | | `iteration.scope_remove` | iteration.manage, human |
| `iteration_review_save` | `/iterations/review.php` | **iteration**, review, retrospective | restore prior | | | `iteration.review` | iteration.manage |
| `iteration_close` | `/iterations/close.php` | **iteration**, **unfinished[]** (each item with carry or return) | — | ✔ | | `iteration.close` | iteration.manage, human |
| `iteration_cancel` | `/iterations/cancel.php` | **iteration**, **reason** | — | ✔ | | `iteration.cancel` | iteration.manage, human |

Closing never completes or approves anything: every unfinished item is named and either
carried or returned (ITR-03, AT-20).

## Validation and Releases

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `validation` | `/p/{project}/validation` | what awaits testing, technical readiness, business acceptance and production verification |
| `candidate-add` | `/p/{project}/backlog/{item}/candidates/new` | to register the version to be tested |
| `test-add` | `/p/{project}/backlog/{item}/tests/new` | to record a test result against a criterion |
| `done-check` | `/p/{project}/backlog/{item}/done` | to go through the Definition of Done for an item |
| `dod-view` | `/p/{project}/definition-of-done` | the project's Definition of Done and its approved version |
| `dod-edit` | `/p/{project}/definition-of-done/edit` | to revise the Definition of Done |
| `release-list` | `/p/{project}/releases` | releases by state |
| `release-add` | `/p/{project}/releases/new` | to prepare a release: contents, environment, window, steps, communication, recovery |
| `release-edit` | `/p/{project}/releases/{release}/edit` | to change a release's preparation |
| `release-view` | `/p/{project}/releases/{release}` | one release: the manifest, its authorization, each attempt, verification, follow-up |
| `release-verify` | `/p/{project}/releases/{release}/verify` | to record production verification |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `candidate_register` | `/validation/candidate.php` | **item**, **version_ref**, repository, artifact_digest, summary | — | | | `candidate.register` | evidence.attach |
| `evidence_attach` | `/validation/test.php` | **item**, **candidate**, criterion or check_key, **test_type**, **outcome**, started_at, ended_at, environment, summary, log_ref | — | | | `test_run.record` | evidence.attach (a business test: business.test, human) |
| `done_check_record` | `/validation/done.php` | **item**, **check_key**, **outcome**, note, na_reason | — | | | `done_check.record` | backlog.assess, human |
| `dod_save` | `/definition-of-done/save.php` | **project**, **checks[]**, change_note | — (a new revision) | | | `definition_of_done.revise` | project.manage |
| `release_save` | `/releases/save.php` | **project**, release, **name**, **environment**, window_start, window_end, operator (member), deployment_steps, data_changes, communication, recovery_plan | restore prior | | | `release.save` | release.prepare |
| `release_item_add` | `/releases/item-add.php` | **release**, **item** | remove it | | | `release.item_add` | release.prepare |
| `release_item_remove` | `/releases/item-remove.php` | **release**, **item** | add it back | | | `release.item_remove` | release.prepare |
| `release_request_authorization` | `/releases/request.php` | **release** | — | | | `release.request_authorization` | release.prepare |
| `release_begin` | `/releases/begin.php` | **release** | — | ✔ | | `release.begin` | release.execute, human |
| `release_report` | `/releases/report.php` | **release**, **outcome** (deployed or failed or rolled_back), deviations, detail | — | | | `release.report` | release.execute, human |
| `release_verify` | `/releases/verify.php` | **release**, item, **kind** (business or technical), **outcome**, notes | — | | | `release.verify` | production.verify, human |
| `release_cancel` | `/releases/cancel.php` | **release**, **reason** | — | ✔ | | `release.cancel` | release.prepare, human |

A release is authorized with `approval_record` on its manifest revision. `release_begin`
checks the authorization again at that moment, against the same manifest, inside the window
(APR-02, REL-02). Changing the contents after the request writes a new manifest and the
authorization no longer applies.

## Knowledge and documents

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `guide-view` | `/p/{project}/knowledge/{module}` | a module's guide: approved text, sections with a pending draft, stale sections |
| `entry-add` | `/p/{project}/knowledge/{module}/new` | to draft a guide section |
| `entry-edit` | `/p/{project}/knowledge/{module}/{entry}/edit` | to revise a guide section |
| `entry-view` | `/p/{project}/knowledge/{module}/{entry}` | one section: approved beside draft, its approvals, the items that changed it |
| `conversation-view` | `/p/{project}/conversations/{conversation}` | the discussion a record came from |
| `export-list` | `/p/{project}/documents` | to export one of the six records as a document, and past exports |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `entry_save` | `/knowledge/save.php` | **module**, entry, **section**, **title**, **body**, content_kind, item | — (a new revision) | | | `knowledge.revise` | knowledge.propose |
| `propose_knowledge_update` | `/proposals/knowledge.php` | **module**, entry, **body**, **item** | withdraw | | | `proposal.create` | agent |
| `entry_mark_stale` | `/knowledge/stale.php` | **entry**, **reason** | clear | | | `knowledge.mark_stale` | knowledge.propose |
| `entry_verify` | `/knowledge/verify.php` | **entry**, **version** | — | | | `knowledge.verify` | knowledge.approve_technical or knowledge.approve_business, human |
| `message_post` | `/conversations/post.php` | conversation, subject_type, subject, **body** | — | | | `message.post` | project.comment |
| `attachment_add` | `/attachments/save.php` | **record_type**, **record**, **file**, visibility | delete | | | `attachment.add` | project.comment |
| `attachment_delete` | `/attachments/delete.php` | **attachment** | — | ✔ | deletion | `attachment.delete` | the uploader or implementation lead |
| `document_export` | `/documents/export.php` | **document_kind**, **subject** | — | | | `document.export` | project.read |

## Handoff

Screens:

| Screen id | URL | When the user wants… |
|---|---|---|
| `peer-list` | `/settings/peers` | the installations this one is paired with |
| `peer-add` | `/settings/peers/new` | to pair another installation |
| `transfer-view` | `/p/{project}/handoff` | the handoff: the step it is at, unresolved errors, the last good step, what is safe to retry |
| `transfer-mapping` | `/p/{project}/handoff/people` | (target) to match the source's people to accounts here |

Actions:

| Action | File | Params | Undo | Confirm | Agent approval | Log | Who |
|---|---|---|---|---|---|---|---|
| `peer_pair` | `/settings/peers/pair.php` | base_url, code | revoke | ✔ | | `peer.pair` | *transfer.operate*, human |
| `peer_revoke` | `/settings/peers/revoke.php` | **peer** | — | ✔ | | `peer.revoke` | *transfer.operate*, human |
| `transfer_prepare` | `/handoff/prepare.php` | **project**, **peer**, exclusions[] | abort | ✔ | | `transfer.prepare` | *transfer.operate* and system owner, human |
| `transfer_freeze` | `/handoff/freeze.php` | **transfer** | abort (before commit) | ✔ | | `transfer.freeze` | *transfer.operate*, human |
| `transfer_map_person` | `/handoff/map.php` | **transfer**, **source_actor**, member, unmapped | restore prior | | | `transfer.map_person` | (target) system owner, human |
| `transfer_accept` | `/handoff/accept.php` | **transfer** | — | ✔ | | `transfer.accept` | (target) system owner, human |
| `transfer_commit` | `/handoff/commit.php` | **transfer** | — | ✔ | | `transfer.commit` | *transfer.operate*, human |
| `transfer_retry` | `/handoff/retry.php` | **transfer** | — | | | `transfer.retry` | *transfer.operate*, human |
| `transfer_abort` | `/handoff/abort.php` | **transfer**, **reason** | — | ✔ | | `transfer.abort` | *transfer.operate*, human (refused after commit) |

Activation at the target and the acknowledgement back are machine steps of the JSON API
below, never a person's click.

## The JSON API (for machines, not people)

Versioned at `/api/v1/`, described by an OpenAPI document published with the code
(API-01). Everything a person or an agent does goes through the actions above.

| Endpoint | Caller | Purpose |
|---|---|---|
| `GET /api/v1/health` | anyone on the host | liveness, migration version, queue depth |
| `POST /api/v1/callbacks/tests` | an `execution_tokens` bearer, purpose `test_results` | report automated test results for one project (VAL-01) |
| `POST /api/v1/callbacks/deployments` | an `execution_tokens` bearer, purpose `deployment` | report a deployment outcome for one release attempt (REL-03) |
| `POST /api/v1/peers/pair` | a paired-to-be installation, with a pairing code | exchange public keys |
| `POST /api/v1/transfers/{transfer}/package` | a paired installation, signed | deliver the draft or final package |
| `POST /api/v1/transfers/{transfer}/accepted` | the target, signed | tell the source the target's owner accepted |
| `POST /api/v1/transfers/{transfer}/activate` | the source, signed | deliver the activation receipt; the target activates that generation exactly once |
| `POST /api/v1/transfers/{transfer}/acknowledge` | the target, signed | acknowledge activation |

Every one is idempotent by `Idempotency-Key`, answers errors as
`{code, message, fields, correlation_id, retry}` and never says whether another tenant's
record exists (API-02, API-03).
