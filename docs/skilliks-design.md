# Skilliks AI: the design (Phase 1)

2026-12-09 · **for the owner's checkpoint.** No PHP is written until this, the
[tool surface](skilliks-mcp-tool-surface.md) and the
[action manifest](skilliks-action-manifest.md) are approved.

What the application is and why is in [the specification](maluos-implementation-manager.md)
and [Phase 0](phase0-memory-model.md). This document is the schema: every table, where its
shape came from, and the rules the database enforces by itself.

## 1. The shape of it

- **17 migrations, 90 tables**, in `db/`, loaded in order by the kernel's installer into
  `<tenant>_skilliks`. `tests/phase1/run.sh` loads them into a scratch database and runs nine
  groups of checks on the rules in section 3.
- **Three database roles:** `skilliks_rw` (PHP, the only writer), `skilliks_records_ro` and
  `skilliks_activity_ro` (the two MCP servers, which read `mcp_*` views only).
- **The tenant boundary is in every row.** Each project-owned table has `organization_id`
  and `project_id` with a composite foreign key to `projects (id, organization_id)`, and
  children reference their parent as `(id, project_id)`. A row cannot name a parent in
  another project or organization; the database refuses it (invariant 1).
- **Two ids.** A bigint key, the house convention, for joins and URLs; and a `uuid`, which
  is the record's identity across installations in a handoff (XFR-01).
- **Approvable content is revisions.** Nine kinds of record (Charter, Blueprint, decision,
  backlog item, Definition of Done, knowledge entry, release manifest, installation plan,
  inference policy) keep a `current_revision_id` into one table, `content_revisions`.
  An approval names one revision. Nothing has an "approved" flag.
- **`lock_version`** on every record a person edits: a stale update is refused with the
  current version (API-02).

## 2. Every table and its provenance

`reuse` = the canonical definition, copied; `new` = nothing in the estate was close, and why
is in the header of the migration. Six sibling schemas were compared (Projects, General
Ledger, Spaces, Help Desk, HR, Consultant Tracking) and the catalogue in the contract's
`shared-schema.md`. Nothing is `read` from another application: an implementation's records
are all its own.

| Migration | Tables | Provenance |
|---|---|---|
| 001 | `members`, `departments`, `department_members`, `directory_sync_state`, `sso_nonces`, `member_sessions` | reuse: the kernel contract, as Projects `db/001` has it |
| 002 | `activity_log`, `activity_ingest_state` | reuse: the kernel contract. appended: `organization_id`, `project_id`, `entity_uuid`, `correlation_id` |
| 003 | `mcp_access_tokens` | reuse: verbatim (HR `db/003`) |
| 004 | `app_settings` | reuse of the one-row skeleton; own columns (`mode`, `display_name`) |
| 005 | `skilliks_rights`, `skilliks_roles`, `skilliks_role_rights` | reuse: the roles catalogue of Projects `db/005` |
| 006 | `customer_organizations`, `organization_members`, `projects`, `project_phase_events`, `project_memberships`, `project_capabilities`, `project_role_capabilities`, `delegations` | new |
| 007 | `content_revisions`, `approvals`, `approval_conditions`, `review_requests` | new |
| 008 | `attachments`, `notes`, `notifications`, `notification_prefs`, `notification_outbox` | reuse: General Ledger `db/009` and `db/014` (outbox as Spaces has it). appended: tenant columns, `uuid`, `visibility`, `dedupe_key`, `why`, `action_url` |
| 008 | `outbox_events`, `idempotency_keys` | new |
| 009 | `methodology_versions`, `project_people`, `project_departments`, `workflows`, `questions`, `answer_revisions`, `decisions`, `decision_questions`, `decision_dependencies` | new |
| 010 | `charters`, `blueprints`, `customer_sites`, `environments`, `components`, `observations`, `retained_systems`, `integrations` | new |
| 011 | `catalog_applications`, `project_modules`, `module_dependencies`, `installation_plans`, `installation_checks` | new |
| 012 | `backlog_items`, `item_modules`, `acceptance_criteria`, `item_links`, `item_flags`, `item_estimates`, `item_status_events`, `definition_of_done`, `done_checks` | new (decision 17) |
| 013 | `iterations`, `iteration_scope_events` | reuse of the shape of Projects' `sprints` and `sprint_scope_events` under the specification's names (decision 17); states and events widened; columns appended |
| 014 | `item_candidates`, `test_runs`, `releases`, `release_items`, `release_attempts`, `release_verifications`, `execution_tokens` | new |
| 015 | `knowledge_entries`, `knowledge_item_links`, `conversations`, `conversation_messages`, `document_exports` | new |
| 016 | `agent_dispatches` | reuse: General Ledger `db/014`; the `kind` list is ours |
| 016 | `agent_assignments`, `data_categories`, `inference_policies`, `agent_runs`, `tool_attempts`, `agent_proposals` | new |
| 017 | `instance_identity`, `instance_peers`, `pairing_codes`, `transfers`, `transfer_events`, `import_mappings` | new |

**Names chosen to avoid a collision** with a different concept elsewhere in the estate:
`customer_organizations` (Help Desk has `organizations`), `customer_sites` (the ledger and
txtSchedules have `sites` as a mirror of kernel scopes), `conversation_messages` (`messages`
already has two shapes), `retained_systems`, `project_people` (not `contacts`, the CRM's).

**For the contract's catalogue.** These become canonical for the next application and
should be added to `shared-schema.md` when this is built: `content_revisions` and
`approvals` (a decision bound to an exact version of anything), `outbox_events`,
`idempotency_keys`, `delegations`.

## 3. What the database enforces by itself

Each of these is checked by `tests/phase1/run.sh`.

| Rule | How | Requirement |
|---|---|---|
| A membership opens a project; nothing else does, not even being the super-admin | `skilliks_in_project()`, `skilliks_in_organization()` | IAM-01, IAM-03, AT-01 |
| A capability comes from a project role (optionally limited to a module) or a live delegation | `skilliks_can(project, capability, module)` over `project_role_capabilities` and `delegations` | IAM-02 |
| A capability marked human-only is never an agent's, by role or by delegation | the same function; and a trigger on `approvals` refuses an agent as approver | IAM-04, AT-07, AT-12 |
| An approval and a revision cannot be edited | triggers, and no UPDATE or DELETE grant to `skilliks_rw` | APR-01, invariant 3 |
| An approval of revision 1 says nothing about revision 2 | `revision_approval(revision, type)` | APR-04, invariant 4 |
| A conditional approval counts only when each condition has evidence and a verifier | `approval_is_satisfied()` and a CHECK | APR-03 |
| The latest decision on a revision stands; a later rejection displaces an approval | `revision_approval()` | APR-01 |
| A project never drops to no System Owner | trigger on `project_memberships` | IAM-02 |
| Capture needs only a description and a requester | NOT NULL and CHECK on `backlog_items` | BLG-01 |
| No self-dependency and no cycle of blocking dependencies | CHECK and trigger on `item_links` | BLG-04 |
| A duplicate names the item that survives | CHECK | BLG-04 |
| One active iteration per project | partial unique index | ITR-01 |
| A business test is a named person's; an automated run is never one | CHECKs on `test_runs` | VAL-01, invariant 5 |
| One open deployment attempt per release | partial unique index | REL-02 |
| A blocked agent run says why | CHECK | AGT-04 |
| An unknown cost is NULL, never zero | column design on `agent_runs` | AGT-06 |

## 4. What is code, not schema

The transitions and their guards are PHP, one function per transition, each in one
transaction with its audit row and outbox event (NFR-02): the backlog state machine
(BLG-05), the release states (REL-02), the decision states (DIS-03), phase changes (2.3),
and the six steps of the handoff (section 11). A generic update can never set a status:
`skilliks_rw` writes the status column only through those functions, and
`item_status_events` records the evidence each guard saw.

The `mcp_*` views are written with the MCP servers (builder Phase 4), one per table the tool
surface reads, each a `security_barrier` view filtered by `skilliks_in_project()`.

## 5. Decisions taken in this design, for the owner to confirm or change

1. **Planned and Completed are stored as `future` and `closed`.** That is what reusing the
   shape of `sprints` means (decision 17): the canonical state words stay in the column and
   the screen says Planned, Active, Completed, Cancelled, as the specification does.
2. **A person named in discovery is not yet a user.** `project_people` holds names; a row
   gains `member_id` when the person is invited and signs in. Roles proposed in discovery
   (`role:` on a person question) become memberships only then, by a person's action.
3. **A consultant's answer on someone's behalf is an answer, never an approval.**
   `answer_revisions` keeps both the responder (who said it) and who typed it.
4. **The handoff stages into the real tables.** An imported project exists as ordinary rows
   under a project whose `authority` is `staged`: invisible to work, unwritable, and
   discardable until the source commits. There is no second, parallel staging schema to keep
   in step with the real one.
5. **Consultant-private material.** Attachments and conversations carry a `visibility`
   (`project` or `consultant_private`); private ones are not exported in a handoff (XFR-01).
6. **Open decisions C, D and E of the inventory** are designed here as I recommended:
   a JSON API only for the handoff and execution callbacks (`execution_tokens`); agents run
   in the kernel, with `agent_runs` as the application's record around each run; and the
   application's own instance keypair with pairing codes. Each is contained in one
   migration (014's last table, 016, 017) and can change without touching the rest.

## 6. Not yet designed

- The six document templates (DOC-01) as data in `methodology/`: with M2 and M6.
- Search across records (`search_index` of Spaces is the canonical shape): added with the
  first slice that needs it, as a reuse.
- The package format of a handoff (XFR-02): with M5.
