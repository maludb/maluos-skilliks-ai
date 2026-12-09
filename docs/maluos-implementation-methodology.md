# MaluOS Implementation Methodology

Version 1.0 — Working methodology  
December 8, 2026  
For small and midsized businesses implementing MaluOS Business applications

## 1. Purpose and scope

MaluOS implementations begin with a defined infrastructure and inference architecture, assemble a working foundation from existing business applications, and use collaboration among business owners, subject matter experts (SMEs), consultants, and specialist AI agents to identify gaps, integrate retained systems, and deliver verified improvements iteratively.

The methodology is designed for companies with limited internal IT staffing. Responsibilities must be explicit, but a separate employee is not required for every role. Consultants can provide technical leadership and operations; agents provide persistent module knowledge and assistance throughout implementation and ongoing use.

This document defines the implementation lifecycle, roles, decision authority, iterative workflow, minimum records, reusable templates, and vocabulary. It describes the intended method, not a claim that every automation described is already implemented in MaluOS. Record maintenance and agent actions should be automated as the available platform capabilities permit.

## 2. Agile foundation

The methodology is Agile-based and Scrum-informed. It adapts selected practices to small-company ERP implementation rather than claiming conformity with the full Scrum framework.

The Agile Manifesto emphasizes collaboration among people, useful software, active customer involvement, and adaptation. Processes, documentation, agreements, and plans remain valuable. For MaluOS, these priorities mean:

| Value in practice | Application |
|---|---|
| People collaborate directly | Business users explain actual work to consultants and module agents. |
| Progress is demonstrated | Measure usable business capabilities, not documents produced or code generated. |
| Business owners remain involved | Review working applications and decide what needs refinement. |
| Plans respond to learning | Revise priorities as actual use reveals requirements and dependencies. |

### Operating principles

1. **Start with a working standard.** Use the reference architecture and application library; demonstrate base workflows before extensive customization.
2. **Organize around business outcomes.** Deliver useful workflows, including those spanning several modules.
3. **Refine through real examples.** Use representative transactions and exceptions to discover and validate requirements.
4. **Prefer configuration before customization.** Modify code when the business benefit justifies ongoing maintenance.
5. **Give every module an expert agent.** Ground its assistance in module capabilities, company configuration, approved rules, and decisions.
6. **Keep human accountability explicit.** Named people own business acceptance, technical quality, and release authority.
7. **Deliver small, verified increments.** Each increment has observable acceptance conditions.
8. **Protect the whole ERP.** Consider shared data, permissions, integrations, and downstream behavior.
9. **Preserve implementation knowledge.** Maintain decisions, tests, configuration, and operating guidance as work happens.
10. **Match delivery to business capacity.** Limit work to what SMEs can review and users can adopt.

Continuous refinement replaces the pursuit of a perfect system before launch. Production readiness is determined by agreed business and operational criteria.

## 3. Roles and accountability

| Role | Responsibilities and authority | Typical assignment |
|---|---|---|
| System Owner | Owns business goals, funding, overall scope, backlog ordering, acceptable risk, hosting decisions, and production authorization. Defines delegated authority. | Owner, COO, CFO, or senior manager |
| Business Process Owner | Owns intended process behavior and accepts changes for a business function. Resolves business-rule questions within delegated scope. | Department manager or designated business leader |
| Business SME | Explains actual work, exceptions, and data; validates requirements and practical usability; performs representative business tests. | Experienced employee |
| Implementation Lead | Coordinates the backlog, dependencies, iteration planning, reviews, blockers, and adoption. | Lead consultant or internal lead |
| Solution Architect | Designs database, servers, inference, integration, and application boundaries; evaluates cross-module effects. | Consultant, often also Implementation Lead |
| Platform Operator | Installs and operates environments; manages access, monitoring, updates, backups, restoration, inference services, and incidents. | Service provider, consultant, or administrator |
| Implementation Engineer | Configures and modifies applications, builds integrations, migrates data, reviews AI-generated work, tests, and prepares releases. | Consultant or developer |
| Module Specialist Agent | Maintains module context; explains functionality; drafts requirements; supports analysis, implementation, tests, documentation, training, and support within assigned permissions. | At least one agent per module |
| Business User | Supplies examples and feedback, tests daily tasks, participates in training, and reports issues. | Employee using the system |

Roles can be combined. A small implementation may have one executive, a few SMEs, one lead consultant, a service provider, and module agents. A process owner and SME may be the same person, but knowledge of a workflow does not automatically confer authority to approve changes to it.

Coding agents can support Implementation Engineers. Module agents contribute business context and continuity; coding agents perform technical tasks. Neither replaces accountable human judgment.

### Decision rights

| Decision | Accountable human | Supporting participants |
|---|---|---|
| Hosting, inference boundaries, budget, major scope | System Owner | Architect, operator, process owners |
| Overall backlog order and department conflicts | System Owner | Lead, SMEs, module agents |
| Technical approach and readiness | Designated technical consultant | Architect, engineer, operator, agents |
| Business acceptance | Business Process Owner or named delegate | SME, consultant, module agent |
| Production release | System Owner or explicitly delegated release authority | Consultant and operator |
| Production verification | Named process owner/SME and operator for their respective checks | Consultant and agents |

Agents may recommend and record decisions, but cannot approve their own work, expand their own permissions, or commit the company to budget or dates.

## 4. Implementation lifecycle

Steps 1–4 establish the foundation. Steps 5–8 repeat as the system develops. Later discoveries can require revisiting earlier decisions.

| Step | Activities | Required outcome |
|---|---|---|
| 1. Determine database and server architecture | Choose hosting and component distribution, such as one database server and multiple application servers. Address capacity, connectivity, access, backups, recovery, and support ownership. | Approved infrastructure design and named operator |
| 2. Determine inference sources | Select local and cloud inference; define routing, permitted data, escalation, connectivity behavior, and spending limits. | Agreed inference design and operating rules |
| 3. Select existing applications | Choose MaluOS Business applications from the library, identify dependencies and module agents, and establish initial scope. | Initial application portfolio |
| 4. Set up the development environment | Install the MaluOS database server, application kernel, selected applications, and agent configuration. Establish version control, representative test data, and repeatable deployment. Define test and production arrangements. | A working baseline for demonstrations and refinement |
| 5. Identify functional gaps | Walk through real scenarios with the System Owner and SMEs. Distinguish existing capability, configuration needs, and missing functionality. | Prioritized backlog with acceptance criteria |
| 6. Identify retained-system integrations | Identify systems not being replaced, data ownership, mappings, exchange methods, synchronization, permissions, and failure handling. | Integration requirements linked to the backlog |
| 7. Use AI to implement modifications | Configure, modify, integrate, test, and document with agent assistance and consultant review. | Verified increments ready for business acceptance and release preparation |
| 8. Iterate and improve | Demonstrate, validate, reprioritize, release when ready, and learn from operating experience. | An improving system and maintained organizational knowledge |

Known integrations should be identified during application selection when they affect architecture or scope; step 6 makes their detailed requirements explicit.

### Deployment profiles

| Profile | Database and applications | Inference | Operating implications |
|---|---|---|---|
| Cloud | Cloud infrastructure | Cloud providers | Cloud administration, connectivity, provider management, usage costs |
| Hybrid | On premises | Cloud providers | Local server operations plus controlled transmission of context to cloud models |
| Local AI with cloud escalation | On premises as the standard profile | Local models for suitable work; frontier providers for approved complex work | Local inference capacity, model operations, workload routing, escalation rules |

The agent runtime coordinates tasks and tools. Models provide inference. The same module agent may use different models while retaining its identity, knowledge, and permissions.

On-premises data storage does not imply that all data processing remains local. Cloud prompts can contain business records or documents. The design must specify permitted processing locations, data categories, redaction needs, and fallback behavior.

Cloud escalation is governed by policy: eligible tasks, approved providers, permitted context, cost limits, approval requirements, and behavior during outages. A more capable model receives no additional system authority merely because a task is complex.

Before installing the baseline, record ownership, architecture, inference choices, support coverage, budget, recovery expectations, and release authority in the Implementation Charter and System Blueprint. These two records incorporate the previously discussed Ownership and Hosting Charter; a separate document is unnecessary.

## 5. Iterative delivery process

Use one- or two-week iterations as the starting cadence. Maintain one shared Product Backlog, with views by module. The business team and implementation team select work that can be completed and validated within available capacity.

### 5.1 Identify and capture

Sources include baseline demonstrations, process walkthroughs, integration discovery, tests, daily use, and support incidents. An SME can describe a problem conversationally. The module agent checks existing functionality, asks clarifying questions, and drafts a backlog item. The SME confirms the business meaning.

Initial capture requires only a description and requester. Add detail progressively; avoid making a long form a prerequisite to reporting a need.

### 5.2 Assess and prioritize

The consultant and relevant module agents check duplication, configuration options, technical approach, dependencies, data effects, and cross-module impacts. SMEs describe business consequences. Estimates are reviewed by the consultant.

| Priority | Meaning |
|---|---|
| Required for launch | An agreed essential workflow, control, or integration cannot operate acceptably without the item |
| Next | Material improvement following launch requirements |
| Later | Useful change with a workable current alternative |
| Deferred | Intentionally outside active scope |

The System Owner orders the backlog using business impact, dependencies, effort, and capacity, resolving conflicts between departments. Category alone does not establish order. Agents recommend priorities; people make commitments.

### 5.3 Select and plan

Agree an Iteration Goal and select a feasible set of items. A change is ready when its purpose and acceptance criteria are clear, an SME is available, dependencies are understood, and the work is small enough to implement and validate. These are local readiness checks, not an additional formal Scrum requirement.

Split large requests into useful increments. Limit simultaneous work to the business team's review capacity. If urgent work arrives, the System Owner and Implementation Lead agree what is displaced, record the tradeoff, and update the iteration plan.

### 5.4 Implement

1. Check whether configuration satisfies the requirement.
2. Confirm the approach and effects on other modules.
3. Implement in development using agents within approved permissions.
4. Run relevant technical, workflow, integration, and access tests.
5. Update documentation and the change record.
6. Prepare a demonstration against acceptance criteria.

The consultant reviews AI-generated work and remains responsible for technical quality. For cross-module changes, name one coordinating consultant and a business owner for acceptance of the full workflow; obtain affected process owners' input as appropriate.

### 5.5 Validate and approve

Technical readiness, business acceptance, and production authorization are separate decisions, even if one person fills several roles.

| Change category | Approval route |
|---|---|
| Routine change within delegated scope, without material impact on shared data, access, or controls | Process Owner accepts; designated authority releases under recorded delegation |
| Significant rule, shared-data, permission, or cross-module change | Relevant Process Owners accept; System Owner authorizes release |
| Budget, hosting, inference data boundary, or major scope change | System Owner approves the decision before dependent implementation proceeds |

Test representative transactions and exceptions. An unmet acceptance criterion returns the item for correction. A newly discovered requirement becomes a linked item when it expands the agreed scope.

### 5.6 Release and observe

The consultant and operator deploy through the agreed process, confirming data changes, communication, and recovery arrangements. The SME verifies the workflow in production; the operator checks technical behavior. Record results and handle defects through the backlog. Agents assist with user questions and evidence collection.

Iteration boundaries do not force release timing. Accepted work can wait for an operating window, and an iteration can contain multiple releases.

### 5.7 Review and improve

Demonstrate outcomes, inspect progress toward the business goal, and adjust future priorities. Briefly discuss what helped, what caused difficulty, and one or two improvements to the working process. The System Owner confirms the next priorities.

| Activity | Participants | Starting cadence |
|---|---|---|
| Capture needs and answer questions | SMEs, consultants, agents | As needed |
| Backlog refinement and ordering | System Owner, lead, relevant SMEs | Weekly; approximately 30 minutes |
| Planning | Lead, delivery participants, business decision owners | Start of each iteration |
| Demonstration and review | Consultant, relevant SMEs and process owners | Every one or two weeks |
| Retrospective | Lead and participating team members | Briefly at each iteration end |
| Release | Consultant and operator with release authority | Agreed operating windows |

Agents maintain progress summaries; short coordination discussions occur as needed. Do not require every employee to attend every discussion.

## 6. Quality and workflow states

The shared Definition of Done applies to every increment:

- Acceptance criteria have been demonstrated and required business acceptance recorded.
- Relevant technical, integration, and permission checks pass.
- Configuration and user/operating documentation reflect the change.
- Deployment and recovery instructions are sufficient for the change.
- No unresolved issue prevents its intended use.

“Done” means ready for release under this methodology. It is distinct from production authorization and successful deployment.

| Status | Meaning and transition evidence |
|---|---|
| Proposed | Need captured with requester |
| Assessed | Existing capability, impacts, approach, and dependencies reviewed |
| Ready | Readiness checks met; eligible for iteration selection |
| In progress | Selected work is being implemented and technically verified |
| Business review | Ready for SME demonstration and acceptance |
| Ready for release | Definition of Done met; production authorization may still be pending |
| Released and verified | Authorized deployment completed and production checks recorded |

Blocked and deferred are visible flags with a reason, responsible person, and next action. Rejected or duplicate items retain their disposition and any linked replacement. Approval does not survive a material change without renewed review.

An accepted increment means a business user can complete the agreed workflow with representative data, appropriate permissions, correct downstream results, and sufficient guidance. Code generation or a successful build alone does not establish completion.

## 7. Documentation and agent maintenance

Maintain six linked record types. Generate document exports when needed rather than duplicating the same facts across files.

| Record | Scope | Agent maintenance | Human responsibility |
|---|---|---|---|
| Implementation Charter | One per implementation | Draft from discussions; flag unanswered questions | System Owner approves goals, scope, authority, and material revisions |
| System Blueprint | One living system reference | Maintain verified inventory and propose design updates | Consultant validates; owner approves material operating decisions |
| Product Backlog | One shared list with change cards | Draft, link, track, and collect evidence | Owner orders; SMEs confirm; process owners accept |
| Iteration Record | One per cycle | Prepare plan, summarize review, track follow-up | Team agrees feasible work and confirms decisions |
| Release Record | One per production release | Assemble evidence and draft instructions | Release authority approves; operator/consultant deploys |
| Module Knowledge and Operations Guide | One per module | Draft guidance and flag stale content | SMEs validate business guidance; consultant validates technical procedures |

Rules for agent maintenance:

- Preserve stable IDs, linked evidence, authorship, and revision history.
- Distinguish proposed, approved, and observed information.
- Label assumptions and unverified statements; identify their source.
- Record actual test results rather than inferring success from intended actions.
- Preserve who approved which version, when, and under what conditions.
- Treat silence as absence of approval.
- Never substitute an automated test result for business acceptance.
- Update approved knowledge through the assigned review process.
- Keep secrets out of general records; reference the approved credential location.

Complex integrations, migrations, or other unusually detailed work may have linked specifications. Routine changes use the change card, not a separate requirements document.

## 8. Reusable templates

Replace bracketed prompts with implementation-specific content. These are field sets for structured records or copyable document sections. Leave fields pending until the corresponding decision is made.

### Template A — Implementation Charter

**Implementation:** [Name]  
**Version / status / date:** [Version; draft or approved; date]  
**System Owner:** [Name and contact]

| Field | Entry |
|---|---|
| Business goal | [Outcome the implementation should accomplish] |
| Success measures | [Measure, baseline where available, target, and reviewer] |
| Initial scope | [Business functions and selected boundaries] |
| Deferred scope | [Explicit exclusions or later capabilities] |
| Roles | [Named role assignments and delegates] |
| Decision authority | [Prioritization, business acceptance, release authority, limits] |
| Constraints | [Budget, availability, dates, operating restrictions] |
| Working agreement | [Iteration length, reviews, communication, urgent-work handling] |
| Quality agreement | [Reference Definition of Done and any justified additions] |
| Hosting and operations | [Selected profile; reference Blueprint; named operator] |
| Approval | [Person, decision, exact version, date, conditions] |

### Template B — System Blueprint

**System / blueprint version:** [Name and version]  
**Technical owner / operator:** [Names]  
**Last verified:** [Date and verifier]

| Section | Entry |
|---|---|
| Architecture | [Database servers, application servers, locations, connectivity; diagram if useful] |
| Environments | [Development, test, production, versions, separation, deployment method] |
| Capacity and availability | [Expected usage, constraints, recovery expectations] |
| Inference | [Local/cloud models and providers; routing; permitted data; cost limits] |
| Escalation and outages | [When cloud use is allowed; approval needs; queueing/degraded operation] |
| Application inventory | [Application, version, dependencies, business owner, module agent] |
| Agent assignments | [Agent, purpose, knowledge sources, tools, permissions, escalation human] |
| Retained systems | [System, owner, data authority, integration direction and method] |
| Integration handling | [Mappings, timing, reconciliation, error recovery, monitoring] |
| Operations | [Access, monitoring, updates, backup, restore verification, support coverage] |
| Design decisions | [Decision, rationale, approver, date, linked backlog item] |
| State | [Clearly separate planned, approved, and observed configuration] |

### Template C — Product Backlog Item

**ID / title:** [Stable ID and concise title]  
**Requester / date:** [Name and date]  
**Status / iteration:** [Status; iteration if selected]

| Field | Entry |
|---|---|
| Type and modules | [Gap, configuration, integration, defect, improvement; affected modules] |
| Business need | [Who needs what and why] |
| Process Owner / SME | [Names; identify acceptance authority] |
| Acceptance criteria | [Observable outcomes, examples, and exceptions] |
| Existing capability check | [What the base application already does] |
| Proposed approach | [Configuration, modification, integration; rationale] |
| Impact and dependencies | [Data, permissions, controls, modules, integrations, linked IDs] |
| Priority / order / effort | [Category, relative order, reviewed estimate and uncertainty] |
| Assigned delivery | [Consultant, agents, responsible technical reviewer] |
| Blockers | [Reason, owner, next action] |
| Evidence | [Version/change links, test cases, actual results, documentation links] |
| Technical readiness | [Reviewer, version, result, date] |
| Business acceptance | [Approver, version, decision, date, conditions] |
| Release link | [Release ID and production verification result] |

Optional user-story wording: “As [role], I need [capability], so that [business outcome].” Plain business language is equally acceptable.

### Template D — Iteration Record

**Iteration / dates:** [ID; start and end]  
**Iteration Goal:** [One coherent business outcome]  
**Lead:** [Name]

| Field | Entry |
|---|---|
| Selected work | [Backlog IDs and delivery plan; link rather than duplicate] |
| Capacity | [Consultant and SME availability] |
| Dependencies and blockers | [Owner and next action for each] |
| Scope adjustments | [What changed, reason, tradeoff, decision owner] |
| Review | [Demonstrated outcomes, acceptance decisions, unfinished work] |
| Retrospective | [What helped; what hindered; one or two actions with owners] |
| Follow-up | [New/reordered backlog items and next decisions] |

### Template E — Release Record

**Release / target environment:** [ID and environment]  
**Planned window / operator:** [Time and name]

| Field | Entry |
|---|---|
| Contents | [Backlog IDs and precise application/configuration versions] |
| Readiness evidence | [Technical checks and business acceptance links] |
| Deployment steps | [Ordered actions, data changes, dependencies] |
| Communication | [Affected users, training or notice needed] |
| Recovery | [Failure triggers, recovery actions, responsible person] |
| Authorization | [Person, approved release version, decision, date, conditions] |
| Actual deployment | [Time, executor, result, deviations] |
| Production verification | [Business and technical checks, results, names, time] |
| Follow-up | [Defects, monitoring needs, linked backlog IDs] |

### Template F — Module Knowledge and Operations Guide

**Module / version:** [Name and installed version]  
**Process Owner / SME / agent:** [Names or identifiers]  
**Last verified / reviewers:** [Date and people]

| Section | Entry |
|---|---|
| Purpose | [Business functions and scope] |
| Approved workflows | [Steps, roles, examples, exceptions] |
| Business rules | [Rules and linked approvals] |
| Company configuration | [Settings and local modifications, linked changes] |
| Data and integrations | [Authoritative sources, dependencies, reconciliation] |
| User guidance | [Common tasks and exception handling] |
| Operations | [Monitoring, support procedures, recovery references] |
| Escalation | [Who to contact for business and technical issues] |
| Decision history | [Important rationale, dates, approvers, change IDs] |
| Verification | [Approved behavior and version against which guidance was checked] |

## 9. Worked iteration example

An SME reports: “Orders above $10,000 require owner approval. The operations manager should approve during the owner's absence.”

1. The purchasing agent checks base approval capabilities and drafts item PUR-014.
2. The SME clarifies currency, threshold treatment, delegation dates, and exceptions. These are questions to resolve, not assumptions the agent may silently decide.
3. The Process Owner agrees criteria, including requester restrictions and a retained approval record where required by the business.
4. The consultant checks receiving, accounting, permissions, and existing-order effects. The System Owner assigns priority.
5. The team selects the item for an iteration with the goal of operating the approved purchasing workflow.
6. The engineer and agents configure or modify development, then test below/at/above the agreed threshold, active and expired delegation, unauthorized users, and downstream effects.
7. The consultant records technical readiness; the designated business approver validates the identified version. The guide is updated.
8. The release authority authorizes deployment. The operator deploys and the SME verifies production behavior.
9. A new request for reminder notifications becomes a linked backlog item, rather than silently expanding PUR-014.

## 10. Vocabulary and Scrum alignment

Use consistent business-facing terminology. The mappings below describe adaptations, not equivalence of all responsibilities or compliance with Scrum.

| Term | MaluOS meaning or treatment |
|---|---|
| Product Goal | Business outcome in the Charter |
| Product Backlog | Single ordered list of work |
| Backlog Item | One change card |
| Backlog Refinement | Clarifying, splitting, assessing, and ordering work |
| Acceptance Criteria | Item-specific conditions; a complementary practice rather than a prescribed Scrum artifact |
| Increment | A usable, verified addition to the system |
| Definition of Done | Shared quality conditions; distinct from deployment |
| Iteration | Preferred name for the one- or two-week cycle; adapted from Sprint |
| Iteration Goal / Backlog | Goal and selected work plus delivery plan |
| Review | Inspect outcomes and adjust future priorities |
| Retrospective | Improve the working process |
| System Owner | Retained business title; includes backlog accountability associated with Product Owner and broader operating responsibilities |
| Implementation Lead | Coordinates delivery and facilitation; not an assertion of equivalence to Scrum Master |
| Implementation Team | Consultants and engineers supported by agents |
| Daily coordination | Agent summaries and discussions as needed; not called a Daily Scrum |
| User Story | Optional wording for a backlog item |
| Epic | Optional grouping of related changes spanning iterations |
| Story Points / Velocity | Optional; begin with rough effort and observed completion times |

Scrum defines Product Owner, Scrum Master, and Developers as accountabilities, and specifies its events, including the Daily Scrum. This method retains its own role names and iteration model because it adapts those arrangements.

## 11. Using the methodology

At implementation start, assign the human roles and create the Charter and Blueprint. Establish the initial application portfolio and development baseline. Demonstrate real workflows and populate the shared backlog. Agree the Definition of Done and delegated approval rules before beginning changes.

During each iteration, maintain the backlog and Iteration Record, update affected module guides, and create a Release Record for each production deployment. Keep the Charter and Blueprint current when approved decisions change them. Continue the same cycle after launch for support, defects, and improvements.

The governing rule is: every change has a business purpose, a human decision owner, agent-assisted execution, and evidence that it works.

## References

The method above is the MaluOS approach developed in this discussion. Its Agile and Scrum foundations are informed by:

- [Manifesto for Agile Software Development](https://agilemanifesto.org/)
- [Principles behind the Agile Manifesto](https://agilemanifesto.org/principles.html)
- [The Scrum Guide, November 2020](https://scrumguides.org/scrum-guide.html)

