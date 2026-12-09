# M0: what the platform provides

Milestone M0 of [the specification](maluos-implementation-manager.md) (section 14): inspect
the platform before building on it, and resolve the technical decisions of section 15. This
is the inventory, taken 2026-12-09 on the development kernel.

**Sources.** `K/` is the running kernel in `/var/www` (vendored from `maludb-os-core` commit
`0e10ec7`, version 2026.11.19). `INT/` is
`~/maludb-os-integration/skills/os-integration/references/`. `HPB/` is
`~/htmx-php-builder/skills/`. The survey was done by a research agent; I checked the claims
marked ✓ against the source myself. The others are the agent's reading and should be
confirmed when the adapter they concern is built.

**Sibling schemas:** none is installed on this host. Six were read from their repositories
for Phase 0 ([phase0-memory-model.md](phase0-memory-model.md), section 5); the table-by-table
provenance the contract requires (`INT/shared-schema.md`) is Phase 1's work.

## Summary

| Adapter (spec section 15, API-06) | The platform provides | The application must own |
|---|---|---|
| Identity | Sign-on by hand-off token; the member directory and its change feed | Nothing: no login form, no accounts |
| Tenancy and roles | One business per installation; scopes that are sites or departments; role grants by the super-admin only | Organizations, project and module roles, delegation: **no counterpart, see decision A** |
| Application registry | A catalog without versions or dependencies; "my applications" for a signed-in person | Versions and dependencies as consultant-maintained entries (APP-01 allows this) |
| Inference and agents | Agents run in the kernel only; run tokens, tool grants, approvals, the prompt ledger, a monthly budget per agent | Data-class policy, spend reservation, queued and blocked run states |
| Jobs and events | Nothing for applications | An outbox table and its own timers |
| File storage | Nothing | An `attachments` table and files on its own disk |
| Audit | The `activity_log` convention and its shipping to MaluDB | Approval and revision history as its own append-only tables |
| Notifications | SMS only; a MaluMail key for email | The in-app inbox (UX-07) |
| Instance identity | Nothing between two installations | The whole trust exchange of the handoff (**decision E**) |

## 1. Identity and sign-on

- The kernel's launcher redirects to the application's `sso.path` with a 60-second,
  single-use, HMAC-signed token and signed claims (`INT/sign-on-and-directory.md:10-48`).
  The application has no login form and no passwords; it keeps a mirror of `members` under
  the kernel's ids and refuses an unknown id.
- Directory API on the internal port with the application token:
  `K/html/api/v1/directory/{members,departments,memberships,changes,scopes}.php`. The
  application polls `changes.php` each minute.
- Principals are `human` or `agent` only ✓ (`K/db/030_business_foundation.sql:27`). There is
  no service principal; non-person callers are tokens (application, kernel, run).
- A member can be `is_external` ✓ (`K/db/030:30`), restricted to the `user` business role.
  This is how a customer's people can be members of the skilliks.ai kernel (decision 12).

## 2. Tenancy, scopes and roles

- The kernel's tenancy is one business, one server, one database per application
  (`~/maludb-os-integration/skills/os-integration/SKILL.md:107`). There is no organizations
  table in use ✓ (the one in `K/db/031` belonged to a CRM module since removed).
- An application's scope kind is `none`, `location` or `department` ✓
  (`K/db/141_scoped_applications.sql:62`). A scope is a site or a department of the one
  business. There is no "customer" scope.
- Roles: the application publishes its own roles (`app_roles`); only the super-admin grants
  them, per scope, and the application "never creates a scope and never grants a role"
  (`INT/scoped-applications.md:67-105`, `INT/roles-and-rights.md`).
- Grants carry `granted_by`, `expires_at` and `revoked_at` ✓ (`K/db/055:92-95`). There is no
  person-to-person delegation of a capability within an application.

## 3. Catalog and installation

- `application_catalog` has key, name, description, area, kind, vendor, category ✓
  (`K/db/130:28`). No version, no dependencies. `applications.version` is free text.
- An application is described by `maludb-os.json` (`INT/registration.md`) and installed by
  `sudo php /var/www/bin/app_install.php plan|apply <repo>`, idempotently.
- No application ships inside the kernel's package. The precedent for "installed with the
  kernel" is the default applications ✓: `K/bin/install_default_applications.sh` installs
  `hr`, `projects`, `helpdesk`, `spaces` from `github.com/maludb/maludb-os-<key>`, and
  first boot's `apps.install` chooses them.
- A signed-in person's applications: `GET /api/v1/apps/mine.php`, without versions. An
  application cannot list the catalog with its own token.

## 4. Inference and agents

- Agents run only in the kernel (runner on 8815, ledger proxy on 8816). The application
  reaches one through `POST /api/v1/agents/chat.php`, one turn at a time.
- Run states are running, awaiting_approval, succeeded, failed, cancelled
  (`K/db/045_prompt_ledger.sql:29`): no queued or blocked. Cancellation is kernel-side only.
- Tool grants (`agent_tool_grants`), approvals declared in the manifest, the prompt ledger
  and a monthly budget per agent exist. Reserving spend before dispatch does not.
- The model registry knows local and cloud providers; it cannot express which data classes
  may go to which provider (`K/docs/model-providers.md`).
- An application must not hold a model key. The one sanctioned route to a model from an
  application is an application model credential against the ledger proxy
  (`K/docs/build-specs/kernel-application-model-credentials.md`).
- No model key is set on this host, so no agent runs here yet.

## 5 to 8. Jobs, files, audit, notifications

- **Jobs and events:** none for applications. Siblings copy `notification_outbox` and run
  their own systemd timers, declared under `services[]` in `maludb-os.json`.
- **Files:** no kernel API ✓ (nothing under `K/html/api/v1`). The convention is the shared
  `attachments` table with a sha256 and a path on the application's own disk.
- **Audit:** copy `activity_log` verbatim and write only through `log_activity()`; a timer
  ships the rows to the tenant's MaluDB (`INT/memory.md:47-153`). It is append-only by
  grant, not hash-chained.
- **Notifications:** the kernel offers SMS only. The in-app inbox is the application's own,
  copied from the General Ledger's `notifications` tables.

## 9. API style

- The contract requires two read MCP servers (records, activity), an action manifest built
  into `mcp/action_registry.json`, PHP handlers that answer in HTMX and JSON, the command
  bar posting to the kernel's chat endpoint, and `/api/v1/health` (`INT/mcp-and-api.md`).
- A JSON REST API is optional and GET-only among the siblings. OpenAPI, idempotency keys
  and optimistic-lock conflicts have no precedent in either plugin.

## 10. Instance identity

- Each kernel has one ed25519 keypair, `estate_coordinator` ✓ (`K/db/190:48`), used to sign
  envelopes inside one estate. It is not exposed to applications.
- Nothing identifies one installation to another ✓: no instance id, no kernel-to-kernel
  trust.

## 11. Build conventions that bind us

- `htmx-php-builder`'s fixed order: the memory model and roles; then the **entire** schema,
  the MCP tool surface, the action manifest and a build spec per slice; then sign-on and the
  shell; then vertical slices; then the MCP servers.
- Layout `/srv/apps/<key>` with `html/`, `app/features/<f>/`, `db/NNN_*.sql`, `mcp/`,
  `deploy/`, `os/expert.md`. Procedural page controllers, no classes, no modals, 375 px.
- Primary keys are bigint identities by convention. The handoff must preserve ids across
  installations (XFR-01), so project-owned rows need a UUID as well; Spaces' `record_uuid`
  is the precedent.
- The contract names PostgreSQL 17; this host runs 18.7 ✓.

## Decisions this forces

Each has my recommendation. A, D and E change or extend the house contract, which is the
owner's, so they are the owner's to take.

**A. Where organizations and project roles live.** The specification needs organization =
customer as the security boundary, project and module roles, and delegation with expiry
(IAM-01 to 03). The kernel has none of these, and its contract says the application never
grants a role.

- *Recommended:* the application owns `organization`, `membership` and `delegation` as its
  own tables, with scope kind `none`. The kernel authenticates and supplies the people (a
  customer's people as external members on skilliks.ai); the super-admin grants only the
  right to use the application at all. The same schema then runs in both modes and moves
  intact in a handoff. *Correction, same day:* this is the house pattern, not an exception. Projects keeps `project_team` and Spaces `space_members` beside their kernel roles; see [phase0-memory-model.md](phase0-memory-model.md), section 1.
- *Alternative:* one kernel department per customer as the scope. It keeps the contract, but
  every membership becomes a super-admin action, the customer's own installation would need
  an artificial department to hold its one organization, and delegation still needs
  application tables.

**B. How it is "installed with the kernel" (INS-02).** *Recommended:* as a default
application, added to `install_default_applications.sh` and first boot's `apps.install`, with
a catalog key and a row in the kernel's catalog migrations. The owner chose the catalog key `skilliks`
(decision 16). It still has to be settled whether this repository keeps its name or follows
`maludb-os-<key>`.

**C. The JSON API (API-01).** *Recommended:* the house surfaces for everything a person or
an agent does (handlers, action manifest, MCP), with the specification's idempotency keys
and revision conflicts built into those handlers. A separate versioned JSON API with an
OpenAPI description only for what another machine calls: the handoff exchange (section 11)
and the execution callbacks (REL-03).

**D. Inference (AGT-02 to 06).** *Recommended:* agents run in the kernel as the contract
requires; the application keeps its own `agent_run` record around each kernel run to add
what the kernel lacks (queued and blocked states, the source revision, the policy snapshot),
and enforces the data-class policy itself before calling the kernel (AGT-04). Spend is read
from the kernel's ledger; reservation before dispatch is recorded as an unmet requirement
until the kernel offers it. The "isolated adapter with one real provider" fallback of AGT-03
is not used, because it would put a model key in the application.

**E. Trust between two installations (XFR-02, XFR-05).** Nothing exists. *Recommended:* the
application generates its own instance keypair at installation, and the two sides exchange
public keys once, out of band, when the consultant registers the target (a pairing code
shown on one side and typed into the other). The activation receipt is signed with it.
Asking the kernel to expose its coordinator key to applications is the alternative, and a
kernel change.

**F. Jobs, files, notifications, outbox.** No decision needed: the application owns them,
copied from the sibling tables the contract names.

## Requirements with no platform support today

To be carried on the requirement-to-test map as the application's own work, or as unmet:
IAM-02 (delegation), APP-02 (dependency metadata), AGT-05 (queued, blocked), AGT-06 (spend
reservation), AGT-04 (data classification), UX-07 (inbox), API-02 (idempotency, conflicts),
XFR-02 (source trust), NFR-02 (restore including attachments).
