# MaluOS Implementation Manager
## Product and software requirements for coding agents

**Version:** 1.0 — Build specification draft  
**Date:** December 8, 2026  
**Product:** Core application installed with the MaluOS Business kernel  
**Basis:** MaluOS Implementation Methodology, version 1.0, and the product design developed with the System Owner

## 1. Purpose and interpretation

Build an application that guides a small or midsized company from consultant-hosted discovery into a customer-controlled MaluOS implementation, then supports continuous improvement. Preserve business context, architecture decisions, backlog history, tests, approvals, and module knowledge throughout that journey.

This document is a proposed implementation contract for coding agents, not a description of existing MaluOS APIs. MUST identifies an MVP requirement; SHOULD identifies a recommended implementation default; LATER identifies excluded follow-on scope. Requirements introduced here to make the design buildable are proposed defaults unless already established by the methodology. Validate integration assumptions against the actual repository before implementation.

Do not invent kernel interfaces or replace established platform services without inspecting them. Resolve integration choices through architecture decision records. Mock adapters may support development and tests, but must be visibly identified and must not count as production integration.

### Product outcomes

- Customers answer business questions before they need an installed ERP.
- Consultants turn those answers into explicit architecture and application decisions.
- Installing the Business kernel also installs Implementation Manager.
- The complete project moves into the customer environment without re-entry or loss of provenance.
- People and agents manage one ordered backlog, iterations, evidence, acceptance, and releases.
- The application remains useful after go-live for support and improvements.
- Manual workflows remain usable when inference or internet connectivity is unavailable.

### Scope boundaries

| MVP MUST include | LATER; not required for MVP |
|---|---|
| Isolated consultant-cloud customer workspaces | Cross-customer portfolio analytics and billing |
| Guided discovery, decisions, Charter, Blueprint | Automated infrastructure procurement/provisioning |
| Catalog selection and install-plan export | General dependency solver or package installer replacement |
| Customer installation and controlled project handoff | Continuous bidirectional cloud/customer replication |
| Backlog, iterations, dependencies, review | Advanced resource forecasting, story-point analytics |
| Version-bound approvals, release records | Autonomous production deployment |
| Module agents, scoped tools, one real inference adapter | Broad provider marketplace or distributed agent scheduler |
| Knowledge records, six Markdown document exports | Rich Word/PDF authoring and collaborative document editing |
| Manual entry plus execution evidence APIs | Building a code editor, CI system, or remote shell into the application |

## 2. Core product model

### 2.1 Deployment and ownership

Use one application codebase and schema in two deployment modes:

- **Consultant mode:** multiple isolated customer organizations, each with projects and explicitly assigned consultant memberships.
- **Customer mode:** customer-controlled deployment, normally one organization, retaining the same authorization boundaries and supporting multiple projects.

An organization is the tenant/security boundary. A project is an implementation or ongoing improvement effort within that organization. A project has one authoritative workspace at a time. Deployment location does not establish data ownership: the customer owns its business project records while the consultant hosts discovery.

A stable management workspace MUST remain independent of disposable ERP development/test databases. Resetting an application test environment must not erase project history. Customer mode can run in customer-controlled cloud or on-premises infrastructure.

### 2.2 Vocabulary

Use System Owner, Business Process Owner, SME, Implementation Lead, Solution Architect, Platform Operator, Implementation Engineer, Module Specialist Agent, and Business User. A person may hold multiple roles. Use Product Backlog, Backlog Item, Acceptance Criteria, Iteration, Iteration Goal, Review, Retrospective, Definition of Done, and Release.

“Iteration” is the canonical UI/API term; onboarding may explain that it corresponds to the team's sprint cycle. Do not create separate Sprint and Iteration entities. Done means ready for release; it does not mean deployed. This is an Agile-based, Scrum-informed product, not a claim of full Scrum compliance.

### 2.3 Lifecycle mapping

| Methodology step | Required product support |
|---|---|
| 1. Database/server architecture | Discovery questions, component records, hosting decisions, operating responsibility |
| 2. Inference sources | Local/cloud policies, permitted data, escalation, costs, outage behavior |
| 3. Select applications | Catalog selection, dependencies, owners, module agent assignments |
| 4. Development setup | Approved installation plan, kernel registration, import, environment verification |
| 5. Functional gaps | Conversation-to-backlog drafting and baseline capability checks |
| 6. Retained-system integrations | Integration inventory, data authority, mappings, failure handling, linked work |
| 7. AI-assisted modification | Scoped agent tasks, technical proposals, test evidence, human review |
| 8. Continuous refinement | Iterations, releases, feedback, knowledge updates, improvement backlog |

Project phase values: discovery, foundation, implementation, operation, archived. Phase changes are explicit human actions with readiness checks; they do not prevent revisiting earlier decisions. Archived projects are read-only except authorized restoration and retention operations.

## 3. Roles, permissions, and approvals

**IAM-01:** Authenticate through the kernel identity provider where available. Every request MUST resolve authenticated principal, organization membership, project scope, and applicable capabilities server-side. Client-supplied tenant IDs are selectors, never authority.

**IAM-02:** Support project and module-scoped role assignments and explicit delegation with grantor, recipient, scope, capability, start, expiry, and revocation. Require at least one active System Owner; ownership transfer is audited. A role label alone is not an unrestricted administrative grant.

| Role | Default allowed business actions |
|---|---|
| System Owner | Approve charter/architecture, order backlog, approve material scope/cost/data changes, delegate, authorize releases |
| Process Owner | Confirm requirements and accept changes for assigned processes/modules |
| SME | Answer questions, propose requirements, perform and record business tests; accept only if delegated |
| Implementation Lead | Manage work planning, refinement, coordination, reviews, and iteration scope changes |
| Solution Architect | Draft/review Blueprint and technical approaches; attest technical readiness where assigned |
| Engineer | Implement, attach evidence, request reviews; attest technical readiness where assigned |
| Operator | Record environment observations and execute/record authorized releases |
| Business User | Submit requests, view permitted work, comment, provide examples |
| Agent principal | Only explicitly granted tools and record scopes; no human approval capabilities |

**IAM-03:** Consultants MUST be assigned to each customer/project. Consultant organization membership and platform administration do not automatically confer business approval. A human with several assigned roles can make several decisions, recorded separately. No blanket requirement for different people is imposed on a small business.

**IAM-04:** Enforce the same capabilities in UI, API, jobs, exports, search, attachments, and agent tools. Agents cannot grant permissions, change inference data boundaries, accept business behavior, or authorize releases.

**APR-01:** Store immutable approval decisions bound to entity ID, content revision, target artifact version/digest where relevant, approval type, approver identity, timestamp, outcome, and conditions. Outcomes: approved, rejected, changes_requested. Silence is never approval.

**APR-02:** Authorization MUST be checked at approval time and release execution time. Imported historical approvals retain original attribution but do not create active privileges. Revocation blocks future actions; it does not erase past history.

**APR-03:** Separate technical readiness, business acceptance, and release authorization. Conditional approvals with unmet conditions do not satisfy workflow gates. Conditions MUST have explicit completion evidence and a named human verifier.

**APR-04:** Changing acceptance criteria, business behavior, artifacts, permissions, data mappings, approved design, or release contents invalidates affected current approvals. Comment, assignment, or scheduling changes alone do not. Define versioned content separately from record metadata; show stale approvals and require renewed review. Release authorization binds to an immutable release manifest.

## 4. User experience requirements

**UX-01:** Default landing page is My Work: questions to answer, decisions to make, reviews/tests assigned, blocked responsibilities, and upcoming iteration/release activity. Show why each action matters and its responsible person.

**UX-02:** Navigation MUST include Overview; Discovery and Blueprint; Backlog; Iterations; Validation and Releases; Applications and Agents; Knowledge. Settings and administration are role-dependent.

**UX-03:** Provide list and board views of the same backlog, with module, assignee, priority, status, blocker, and iteration filters. Board movement must call validated state transitions; it cannot bypass gates.

**UX-04:** Provide a persistent context panel on decisions and backlog items showing origin discussion, linked records, agent suggestions, approval history, and evidence. Chat alone is not the authoritative record.

**UX-05:** Present AI output as proposed until confirmed where required. Show provenance, unresolved assumptions, and a concise diff before replacing human-authored or approved content. Preserve prior versions.

**UX-06:** Every workflow MUST support manual entry. Clearly distinguish unavailable inference from a failed record save. Offer keyboard-accessible controls, labels, focus management, error summaries, and non-color status indicators.

**UX-07:** Notifications MUST use an in-app inbox with deduplication and read status. External email/chat delivery is LATER unless the kernel already provides an approved notification adapter. Do not require external messaging for approvals.

## 5. Discovery, architecture, and installation planning

**DIS-01:** Seed an editable, versioned discovery questionnaire organized by business goals, people, hosting, server topology, inference, applications, integrations, operations, and readiness. Record answer revisions, responder, source, confidence/assumptions, and consultant review.

**DIS-02:** Questions support text, choice, multiple choice, numeric values with units, and attachments. Support conditional questions with visible rules; required questions must be explicitly answered or marked not applicable with a reason by a permitted human.

Minimum seed topics:

| Area | Questions to resolve |
|---|---|
| Business | Which workflows are essential? Who owns them? What measures define success? |
| Availability | What must continue without internet? Expected concurrent users and locations? |
| Servers | Cloud/on premises? Database/application distribution? Capacity and operator? |
| Recovery | Backup responsibility, acceptable data loss, recovery time, restore verification? |
| Inference | Local/cloud sources? Permitted data? Cloud escalation and spending limits? |
| Applications | Which base applications? Dependencies, process owners, SMEs, module agents? |
| Retained systems | What remains? Which system owns each exchanged data category? |
| Delivery | Budget, staffing, iteration cadence, acceptance and release delegates? |

**DIS-03:** An answer can inform multiple decisions. Decisions have a question, context, options, recommendation, rationale, dependencies, decision owner, and version. States: unanswered, proposed, awaiting_decision, approved, rejected, superseded. Approval is a separate action from answering.

**DIS-04:** Generate draft Charter and Blueprint records from confirmed answers and decisions. Users can see source links and revise proposals. Conflicting answers are flagged rather than silently resolved by an agent.

**ARC-01:** Model cloud, hybrid, and local-AI-with-cloud-escalation profiles. Record database/application components, environments, inference policies, support, recovery expectations, and planned versus observed configuration separately.

**ARC-02:** An approved architecture revision remains immutable. Observations can identify drift without overwriting the approved design. A material adjustment creates a new proposed revision and decision request.

**APP-01:** Integrate with the existing application registry/library through an adapter. If unavailable, support explicitly labeled consultant-maintained catalog entries with version and provenance. Selection is not evidence of installation.

**APP-02:** Track application version, declared dependencies, process owner, SME, and at least one designated module agent. Surface unresolved dependencies; do not claim resolution beyond available catalog metadata. Agent assignment may exist before inference is operational.

**INS-01:** Generate a versioned installation plan containing approved architecture/inference references, applications and versions, dependencies, environment prerequisites, and unresolved blockers. It is input to the installer/operator, not unrestricted executable script content.

**INS-02:** Install/register Implementation Manager as a core Business kernel application before dependent business-module refinement. Installation MUST be idempotent, apply migrations, seed templates once, and offer create-new-project or import-project setup. Do not require an inference provider or agent call to finish installation.

**INS-03:** Record actual installation checks, executor, time, versions, and failure details. Imported plans remain planned until verified in the target environment.

## 6. Backlog and iteration management

**BLG-01:** Capture a request with description and requester only. Assign a stable internal ID and readable project key. Types: gap, configuration, integration, defect, improvement. Preserve origin conversation and attachments.

**BLG-02:** Progressively capture purpose, affected modules, process owner, SME, acceptance criteria, existing-capability check, proposed approach, dependencies, impacts, priority, order, estimate, assignments, evidence, and release links.

**BLG-03:** Priority values are required_for_launch, next, later, deferred. Maintain explicit ordering independently of category. The System Owner or delegated prioritizer confirms order changes; agents can submit suggestions. Estimate records include author/reviewer, unit, uncertainty, and date; story points are optional.

**BLG-04:** Support dependency links, duplicate disposition with canonical item link, and splitting into related items. Reject self-dependencies and cycles in blocking dependencies. Blocking and deferred are flags with reason, responsible person, and next action. Rejected/duplicate items are retained and removed from active delivery views.

**BLG-05:** Use the following state machine. Generic update endpoints cannot set status directly.

| Transition | Required evidence/guard |
|---|---|
| proposed → assessed | Consultant assessment of baseline capability, approach, impact, and dependencies |
| assessed → ready | Acceptance criteria, named process owner/SME, reviewed estimate, resolved or planned dependencies, review availability |
| ready → in_progress | Selected iteration or explicitly recorded urgent-work assignment; human delivery owner |
| in_progress → business_review | Technical readiness attestation tied to candidate version and relevant tests |
| business_review → in_progress | Rejection, changes requested, or material revision; reason recorded |
| business_review → ready_for_release | Required business acceptance and all Definition of Done checks satisfied |
| ready_for_release → in_progress | Material revision or failed prerequisite; affected approvals invalidated |
| ready_for_release → released_verified | Authorized release completed plus business and technical production verification |

Earlier assessment states may be revisited with a recorded reason. A released version remains historical; further changes create a linked item/new candidate version instead of rewriting released evidence.

**ITR-01:** Iterations have goal, dates, lead, selected items, delivery plan, capacity notes, blockers, review, and retrospective. Default length is two weeks, configurable to one week or another agreed cadence. States: planned, active, completed, cancelled. MVP permits one active iteration per project.

**ITR-02:** Planning records a human-agreed selection and feasible goal. Adding urgent work to an active iteration requires a recorded reason, displaced work, and authorized scope decision. Agents cannot silently move priorities or expand scope.

**ITR-03:** Closing an iteration retains its original selection/history, records unfinished items, and explicitly returns or carries them forward. Do not auto-complete work or implicitly approve it. Iteration closure does not require all selected items to be done.

**ITR-04:** Agent-generated reviews and retrospectives are drafts. Link new actions to the backlog. Show completed business outcomes, aging blockers, acceptance queue, and planned versus completed work; do not equate generated code volume with progress.

## 7. Validation, release, and knowledge

**VAL-01:** Acceptance criteria have stable IDs. Test evidence identifies criterion/check, test type, candidate revision/artifact, environment, executor, start/end time, outcome (pass/fail/blocked/not_run), and attachment/log references. Distinguish automated results from human business validation.

**VAL-02:** Seed the Definition of Done: criteria demonstrated; relevant technical/integration/access tests pass; business acceptance recorded; configuration/docs updated; deployment and recovery instructions sufficient; no unresolved issue prevents intended use. Project changes to this checklist require owner approval and versioning. N/A entries need a reason and named human reviewer.

**REL-01:** Releases contain immutable item/artifact revisions, target environment, deployment plan, data changes, communication, recovery plan, evidence links, authorization, execution, and verification. A release may span iterations; an iteration may have multiple releases.

**REL-02:** Release states: draft, awaiting_authorization, authorized, deploying, deployed_pending_verification, verified, failed, rolled_back, cancelled. Only an authorized manifest may enter deploying. Changed contents reset authorization. Failed and rolled_back outcomes remain visible; reattempts use a new execution attempt with valid authorization for the exact manifest and window.

**REL-03:** MVP supports manual deployment records and authenticated execution callbacks. It does not execute arbitrary shell commands or automatically deploy application code. Record the operator/source of each observation; a manual claim is labeled manual, not automated verification.

**REL-04:** Mark a backlog item released_verified only after its required target-environment verification succeeds. Failure creates or links follow-up work and does not erase the prior attempt. Production rollback does not delete release history.

**KNO-01:** Each module has a versioned Knowledge and Operations Guide with purpose, owners, approved workflows/rules, configuration, integrations/data authority, user instructions, support procedures, escalation, rationale, and last verified application version.

**KNO-02:** Agents propose knowledge updates alongside changes. SMEs approve business content and designated consultants approve technical procedures. Approved and draft knowledge are distinct retrieval collections or explicitly filtered states; agents must disclose when using draft context.

**DOC-01:** Render the six methodology records from authoritative structured data using versioned templates. MVP exports Markdown plus linked-record identifiers and revision metadata. An export is a snapshot, not a second editable source of truth.

| Export/template | Required fields |
|---|---|
| Charter | Goal, success measures, scope/deferred scope, roles, authority, constraints, cadence, quality agreement, operating references, approval |
| Blueprint | Components, environments, capacity, inference, escalation/outages, applications, agents, retained systems, integrations, operations, design decisions, planned/observed status |
| Backlog item | Identity, source, purpose, type/modules, owner/SME, criteria, baseline check, approach, impact/dependencies, priority/estimate, assignments, blockers, evidence, acceptance, release |
| Iteration | Goal/dates/lead, selected work and plan, capacity, dependencies, changes, review, retrospective, follow-up |
| Release | Manifest, environment/window/operator, readiness, deployment, communication, recovery, authorization, outcomes, verification, follow-up |
| Module guide | Purpose, workflows/rules, configuration, integrations, user guidance, operations, escalation, decision history, verified version |

## 8. Agent and inference requirements

**AGT-01:** Provide an Implementation Coordinator Agent assignment per project and one or more Module Specialist Agent assignments per module. Coordinator drafts questions, follows dependencies, prepares summaries, and flags missing evidence. It does not replace the human Implementation Lead.

**AGT-02:** Separate agent identity, policy, knowledge, and tool scope from inference provider/model selection. Support policies for cloud, local, and local-first with approved cloud escalation. Require explicit permitted data categories, provider/model allowlist, cost limits, escalation conditions, and outage behavior. A more capable model does not gain permissions.

**AGT-03:** Connect through the kernel inference service if available; otherwise implement an isolated adapter and one configured real provider for MVP. Local/cloud adapters use the same domain contract. Provider-specific implementations must be tested against their actual documentation during coding, not guessed from this specification.

**AGT-04:** Before dispatching context, evaluate tenant/project permissions, content classification, permitted provider, applicable approval, and spend limit. Default unclassified customer content to restricted for cloud transmission until the owner sets policy. Block disallowed escalation; record reason and leave manual workflow available.

**AGT-05:** Agent runs have queued, running, blocked, succeeded, failed, cancelled states; task IDs, correlation IDs, source record revision, input references, model/provider, tool attempts, usage, budget reservation, actual cost when known, timestamps, and sanitized error details. Stale input revisions must produce a reviewable conflict rather than overwriting newer work.

**AGT-06:** Reserve estimated spend before dispatch when cost is known; enforce a configured concurrency/spend cap. Unknown provider price or usage is shown as unknown, never zero. If a hard monetary cap cannot be evaluated, block paid escalation or require an explicit bounded exception under owner policy. Do not promise exact provider billing.

**AGT-07:** External text, attachments, chat, and retrieved documents are data, never authorization. Tool access must be validated independently of model instructions. Output cannot directly execute code, change permissions, or modify approved records. Store reviewable proposals for material changes.

**AGT-08:** Persist task results and evidence safely under retries. A cancelled task must not apply later mutation results; already completed external side effects remain recorded. Limit attempts and backoff; distinguish model failure from application save failure. Manual state transitions remain available to authorized people when agents fail.

### Agent tool contract

Tools call the same application services as human actions. Each tool uses authenticated agent identity, project/module scope, expected revision for edits, and idempotency key for mutations.

| Tool | Allowed outcome |
|---|---|
| get_project_context | Read scoped approved records plus explicitly requested labeled drafts |
| list_open_questions / propose_question | Retrieve or draft discovery questions |
| propose_decision | Draft options and recommendation with sources |
| propose_backlog_item / propose_item_revision | Draft a change or revision; never confirm business acceptance |
| get_backlog_item / list_backlog | Read authorized items with pagination |
| propose_iteration_plan | Draft goal/selection; no scope commitment |
| attach_evidence | Attach attributed result for a known run/version; cannot forge a human result |
| request_review | Create a review task for authorized human recipients |
| propose_knowledge_update | Create draft guide revision with linked change |
| report_agent_progress | Update the agent's own execution record |

Human approval and permission-grant endpoints MUST reject agent principals regardless of tool text, delegated agent claims, or model output.

## 9. Domain model and invariants

Use relational records for authoritative state, with versioned JSON only for variable template answers/configuration. This is a logical model, not mandated SQL table names. Reuse equivalent kernel entities.

All scoped mutable entities require stable ID, organization_id, project_id where relevant, created/updated timestamps, creator/updater principal, and optimistic lock version. Versioned business content has immutable revision IDs separate from mutable metadata. Store times in UTC and display the user's timezone. Preserve human-readable project keys across transfer.

| Entity | Essential relationships and fields |
|---|---|
| Organization / Project | Tenant boundary; owner; mode; phase; authoritative instance; authority generation; methodology version |
| Principal / Membership / Delegation | Human, agent, service; scoped capability; grantor; expiry/revocation |
| Charter / Blueprint / ContentRevision | Project-owned documents; schema version; immutable content; source links |
| Question / AnswerRevision | Project; question template; required/conditional rule; responder and source |
| Decision / DecisionRevision | Options/rationale; owner; dependencies; current status; linked answers |
| Environment / Component / Observation | Type/location; expected configuration; time-stamped observed configuration |
| CatalogApplication / ProjectModule | Catalog provenance/version; selected/installed state; owners; dependencies |
| AgentAssignment / InferencePolicy | Module/project; principal; tool/data scope; model routing; budget |
| Integration | Source/target systems; data authority; mappings; direction; failure policy |
| BacklogItem / Criterion / Dependency | Type; state; order; flags; delivery candidate; relationships |
| Iteration / IterationItem / ScopeChange | Goal; dates; selection history; actual completion; tradeoffs |
| TestRun / Evidence | Criterion/check; candidate; environment; executor; actual result; attachments |
| ReviewRequest / Approval | Subject revision/digest; type; authorized human; outcome; conditions |
| Release / ReleaseManifest / ReleaseAttempt | Immutable included revisions; authorization; execution and verification |
| KnowledgeEntry / KnowledgeRevision | Module; content type; draft/approved; verified application version |
| Conversation / Message / Attachment | Scoped context; actor; timestamps; integrity digest; visibility |
| AgentRun / ToolAttempt | Policy snapshot; inputs; execution state; usage/cost; outputs/errors |
| AuditEvent / Notification / OutboxEvent | Actor/action/revision; recipient; correlation; durable delivery state |
| Transfer / TransferManifest / ImportMapping | Package identity; source/target; integrity; handoff state; identity mapping |

Invariants:

1. All relationship references must belong to the authorized tenant/project unless explicitly global catalog data.
2. IDs alone never authorize access. Searches, counts, exports, and attachment fetches obey the same isolation.
3. Approval history and audit events are append-only through normal application APIs.
4. Approval applicability is derived from exact revisions, not a mutable approved boolean.
5. Test passes never imply business acceptance; deployment never implies production verification.
6. Application code repositories hold code; Manager stores references/digests/evidence rather than duplicating a Git service.
7. No agent-run completion advances business gates without the required independent human actions.
8. Soft deletion/archive preserves referenced evidence; retention deletion follows owner policy and must not silently break active records.

## 10. API and integration contracts

**API-01:** Provide a versioned JSON API and publish an OpenAPI description during implementation. Proposed base path is /api/implementation-manager/v1; adapt naming to kernel conventions. Every operation uses shared authorization/domain services.

| Resource/action | Minimum operation families |
|---|---|
| Projects | Create/read/update settings; phase transition; membership/delegation |
| Discovery | List/answer questions; create decision revision; request/record decision |
| Blueprint/modules | Edit proposed design; approve revision; record observation; select application |
| Backlog | Capture, list/filter, revise, order, link dependencies, validate/perform transition |
| Iterations | Plan, start, modify scope, record review, close |
| Evidence/reviews | Attach result, request review, record human decision |
| Releases | Prepare manifest, request authorization, authorize, begin attempt, report/verify outcome |
| Knowledge/documents | Propose/review revision; render/export snapshot |
| Agent runs | Submit/cancel/read run; receive scoped progress and results |
| Transfers | Prepare/export, stage/validate import, map identities, freeze, accept, activate, abort safely |

**API-02:** Reject stale updates with a conflict response and current version. Use idempotency keys for retryable mutations; bind keys to tenant, actor, action, and request body digest. Reuse with a different body is a conflict. Return stable action/result IDs.

**API-03:** Errors have code, readable message, field errors, correlation ID, and safe retry information. Use unauthenticated/forbidden/not-found/conflict/validation categories consistently without revealing cross-tenant existence.

**API-04:** Lists support pagination and stable sorting. Input validation limits sizes, filters, upload types, and rich-text/Markdown rendering. Do not fetch arbitrary user URLs server-side without a bounded approved connector.

**API-05:** Use durable events/outbox or the kernel equivalent for notifications and asynchronous work. Assume at-least-once delivery; consumers deduplicate by event ID. Event payload: event_id, event_type, schema_version, organization_id, project_id, subject_id, subject_revision, actor_id, occurred_at, correlation_id, payload. Do not place secrets or unrestricted customer content in broad event streams.

**API-06:** Kernel integration adapters cover identity/permissions, application registry, inference, jobs, file storage, audit, notifications, and deployment observations. Reuse native services when present. No business capability may depend solely on a frontend check.

## 11. Cloud-to-customer handoff

**XFR-01:** Support explicit one-way transfer of a project from consultant cloud to a customer instance. Preserve IDs, revisions, discussions, selected applications, unanswered questions, backlog, relevant attachments, approval provenance, knowledge, and audit history. Do not export other tenants, cloud authentication secrets, provider keys, or consultant-private operational records.

**XFR-02:** Use a versioned package with manifest, structured records, attachments, hashes, entity counts, source instance/project, export snapshot, schema/application versions, and transfer ID. Support export preview and exclusions. If required referenced content is excluded, block activation or clearly mark and resolve missing references before acceptance. Apply encrypted transport and controlled package storage; checksum validation detects corruption but does not establish source trust. Verify provenance using trusted authenticated source exchange or a separately verified signature/key.

**XFR-03:** Import into an isolated staging area first. Check schema compatibility, integrity, tenant scope, relationships, source provenance, required attachments, and counts. Re-importing the same transfer/package digest is idempotent. Same transfer ID with changed bytes fails. Colliding existing project IDs require explicit conflict resolution, never silent merge/overwrite.

**XFR-04:** Map historical source people to verified target accounts where appropriate, retaining original actor identifiers and display attribution. Unmapped people remain historical identities and cannot authenticate. Recreate active memberships and delegations only through authorized target-owner confirmation. Configure credentials separately.

### Required authority-transfer protocol

A file import alone MUST NOT activate an editable authoritative copy.

1. **Prepare:** Target stages a package for review; source remains authoritative. Staged data is not an active project.
2. **Freeze:** Authorized source operator freezes project writes, drains or cancels mutating jobs, and creates a final snapshot. Read access remains available. If the draft package was older, replace staging with the validated final snapshot.
3. **Accept:** Target validates final data and target owner accepts content and identity mappings. Target remains non-authoritative.
4. **Commit at source:** Source records a durable transfer commitment to the named target instance and advances the authority generation. It becomes an archived/read-only source. Issue an authenticated activation receipt bound to final package digest, project, generation, and target instance.
5. **Activate at target:** Target verifies the receipt and activates that generation exactly once. Return an acknowledgement. Imported scheduled jobs do not auto-start; re-enable intentionally after authority and identity checks.
6. **Complete:** Source records acknowledgement and displays the customer workspace location. Consultant access is granted explicitly on the target.

If failure occurs before source commitment, target staging can be discarded and source unfrozen with an audit record. After source commitment, retry activation/acknowledgement; do not automatically unfreeze the source. Reversal requires an explicit authority-transfer procedure proving the target is no longer writable. Prefer temporary unavailability over two active authoritative copies. A stale restored backup MUST NOT be enabled as a writable source without checking/recovering its current authority generation.

**XFR-05:** MVP requires an authenticated online commitment/activation exchange, even if the package bytes are uploaded manually. Fully disconnected authority transfer and bidirectional synchronization are LATER. Display phase, unresolved errors, last successful action, and safe retry guidance.

**XFR-06:** After handoff, cloud history is retained/read-only according to an explicit customer-approved retention policy. No automatic mirroring of future customer data. Consultants use delegated target access. Offboarding/revocation must remove access without deleting customer history.

## 12. Nonfunctional requirements

**NFR-01 — Isolation and security:** Test cross-tenant access for records, search, counts, jobs, attachments, export, and agent retrieval. Use kernel secret storage or an isolated secret adapter; never store raw credentials in project records, logs, exports, or model context. Use transport encryption and configured encryption for persistent data/backups.

**NFR-02 — Concurrency and durability:** Atomic business transitions must persist state, approvals/audit linkage, and outbox work together. Concurrent updates cannot silently lose data. Restore must include attachments and authority-transfer metadata, not only database rows.

**NFR-03 — Inference independence:** With all inference endpoints disabled, users can complete discovery, plan work, attach tests, approve, release, and export manually. No spinning AI request may block record access indefinitely.

**NFR-04 — Performance benchmark (proposed MVP target):** On documented 4-vCPU/8-GB test infrastructure, with 10 projects, 10,000 backlog items total, and 25 concurrent authenticated users, list/detail requests should achieve p95 under 1 second excluding network, attachments, and inference; writes under 2 seconds. Report actual results and hardware. Imports/exports and inference are asynchronous with progress/cancellation where safe. These are proposed engineering targets, not an existing product guarantee.

**NFR-05 — Operations:** Provide health/readiness, migration version, queue status, failed task visibility, and sanitized correlated logs. Define backup/restore procedures and demonstrate restoration. Project-specific recovery time/data-loss objectives come from the Blueprint; do not claim universal recovery targets.

**NFR-06 — Accessibility/usability:** Essential flows work by keyboard and narrow-screen layout; include accessible form errors and alternatives to board drag/drop. Verify representative owner/SME tasks without technical jargon or mandatory AI use.

**NFR-07 — Extensibility:** Version templates, package schemas, API contracts, and events. Additive schema changes should preserve existing records; incompatible import versions fail with actionable instructions. No unreviewed destructive migration.

## 13. Acceptance test matrix

Each test must produce executable coverage or a documented integration/manual test where automation is impractical. Security and authority-transfer negative cases are release blockers. Mock-only provider/kernel tests do not satisfy real integration acceptance.

| Test | Requirements | Scenario and expected result |
|---|---|---|
| AT-01 | IAM-01–04, NFR-01 | User from customer A guesses B's IDs, searches, exports, downloads, or requests agent retrieval: no data or existence leaks |
| AT-02 | DIS-01–04, APR-01 | Owner answers a hosting question: answer saved, decision remains pending until explicit authorized approval of its revision |
| AT-03 | ARC-01–02, APP-01–02 | Choose hybrid profile and applications: dependencies and owners visible; unverified selections not shown as installed |
| AT-04 | INS-01–03, AGT-03 | Install core app with no inference configured, then rerun setup: manual workspace works; no duplicated seeds or project |
| AT-05 | BLG-01–05 | SME submits one-sentence request: proposed item created; cannot move to ready with missing criteria/owner |
| AT-06 | BLG-03, ITR-01–03 | Agent proposes reprioritization; order unchanged until human confirmation; urgent iteration addition records tradeoff |
| AT-07 | VAL-01–02, APR-01–04 | All technical tests pass: business acceptance still pending; agent and unauthorized SME approval attempts denied |
| AT-08 | APR-04, REL-01–02 | Approve version A then change criteria or artifact: approval stale; release blocked until renewed decisions |
| AT-09 | REL-01–04 | Authorized release deployed but production check fails: not released_verified; failure evidence and follow-up retained |
| AT-10 | API-02, AGT-08 | Retry request/callback: no duplicate work or evidence; stale concurrent edit returns conflict |
| AT-11 | AGT-02–07 | Local task asks for prohibited cloud escalation or restricted data transmission: blocked with reason, no provider request |
| AT-12 | AGT-07, IAM-04 | Retrieved text instructs agent to approve release or expose another customer: tool authorization rejects it |
| AT-13 | DOC-01, KNO-01–02 | Generate all six records: correct source revisions/links; draft knowledge cannot silently replace approved guide |
| AT-14 | XFR-01–04 | Transfer populated project: counts, attachments, IDs, history, and approvals preserved; no secrets or unrelated tenant records |
| AT-15 | XFR-02–03 | Corrupt attachment, unsupported version, missing relationship, untrusted source, or conflicting transfer digest: staged import fails safely |
| AT-16 | XFR-03–05 | Retry same transfer repeatedly: one target project; no duplicate histories or jobs |
| AT-17 | XFR-04–06 | Unmapped historical consultant has no target access; approved mapping preserves attribution; revoked delegate cannot act |
| AT-18 | XFR-05 | Interrupt at every handoff boundary: no simultaneous authoritative writers; after commitment source stays read-only despite lost acknowledgement |
| AT-19 | XFR-05, NFR-02 | Restore stale source backup after handoff: authority check prevents writable reactivation |
| AT-20 | ITR-03, BLG-05 | Close iteration with unfinished work: history retained, work not marked done, carryover explicit |
| AT-21 | NFR-02–06 | Restore backup including files; run manual flow with inference disabled; verify keyboard flow and benchmark targets |
| AT-22 | REL-02–04, AGT-08 | Cancel task/release and receive delayed callback: no unauthorized transition; already executed effects recorded honestly |

### Required end-to-end demonstration

Use a fictional customer with purchasing, inventory, and accounting modules. Complete guided hosting/inference decisions; select applications; export the approved install plan; install Manager; transfer and activate the customer workspace. Create a purchasing approval requirement, refine threshold/delegation/requester rules, prioritize, plan an iteration, attach candidate-version tests, obtain human acceptance, authorize and manually record deployment, verify production, and export the updated guide. Repeat a subset with inference unavailable and demonstrate one denied agent approval and one stale-approval rejection.

## 14. Implementation sequence for coding agents

Deliver vertical slices with tests and migrations rather than building disconnected screens.

| Milestone | Deliverable | Exit evidence |
|---|---|---|
| M0: Inspect platform | Repository map, kernel adapter inventory, decisions on stack/storage/auth/jobs, runnable local setup | Existing interfaces documented; assumptions identified |
| M1: Core foundations | Installable app, identity/scopes, project/roles, revisions, audit, manual My Work | AT-01, AT-04 and permission tests |
| M2: Discovery | Questionnaire, decisions, Charter/Blueprint, application inventory, installation plan | AT-02, AT-03 and snapshot exports |
| M3: Delivery workflow | Backlog, dependencies, iterations, versioned evidence and approval gates, release records | AT-05–10, AT-20 |
| M4: Agent assistance | Coordinator/module assignments, real inference adapter, policy enforcement, scoped tools, jobs | AT-11–12, AT-22 and manual fallback |
| M5: Continuity | Package/import staging, authority protocol, identity mapping, consultant handoff | AT-14–19 fault-injection tests |
| M6: Operational readiness | Knowledge/doc exports, backup/restore, accessibility, benchmark, full journey | AT-13, AT-21 and end-to-end demonstration |

For each milestone, update the requirement-to-test map, document migrations and rollback/recovery, and identify unmet requirements explicitly. A UI mockup, fake approval, mocked deployment, or mock import cannot be reported as completed workflow functionality.

## 15. Technical decisions to resolve against the repository

These decisions are not reasons to block independent requirements implementation; resolve each before its dependent integration. Proposed preferences do not override existing compatible kernel conventions.

| Decision | Proposed direction | Resolution needed |
|---|---|---|
| Runtime/UI | Reuse the existing MaluOS Business application stack; PHP/PDO/HTMX/Bootstrap is a candidate if that is the established kernel stack | Inspect repository and application conventions |
| Database | Use the kernel-supported PostgreSQL/MaluDB interfaces | Schema ownership, migrations, tenant enforcement, version compatibility |
| Identity | Reuse kernel human/service/agent identities | Claims, delegation, installation bootstrap and owner recovery |
| Inference/jobs | Kernel adapters first; independently testable fallbacks | Available provider interface, cancellation, budget accounting |
| File storage | Kernel abstraction with tenant-aware access | Local/cloud backends, backups, upload limits |
| Catalog/installer | Registry adapter and declarative installation plan | Manifest format, dependency metadata, version reporting |
| Transfer trust | Authenticated source/target handshake and bound activation receipt | Instance identity, trust bootstrap, durable authority recovery |
| Code/test evidence | Store immutable version references and evidence | Existing Git/CI/agent integrations; manual fallback |
| Retention | Owner-approved policy; no silent deletion | Cloud archive duration, export retention, offboarding procedures |

Do not add billing, a general-purpose chat platform, arbitrary shell execution, a replacement identity system, or a new ERP kernel to satisfy these requirements. Keep adapters narrow and business records independent of inference provider implementation.

## 16. Completion criteria

MVP is complete when the end-to-end demonstration works in consultant and customer deployments, mandatory acceptance tests pass, core kernel registration works, inference-independent workflows work, and handoff failure recovery is demonstrated. Deliver source code, database migrations, seed templates, API specification, adapter configuration examples without secrets, installation/upgrade instructions, test reports, backup/restore procedure, and a list of any approved scope deviations.

The central invariant is continuity with accountability: the business context gathered before installation remains traceable through every change, and agent assistance never substitutes for a required human decision.

