# Build spec: projects, memberships and delegation (slice 2)

Exemplar to replicate: organizations. Specification: 2.1, 2.3, IAM-02, IAM-03, APR-02.
Proves AT-01 for projects and the permission tests of M1.

Schema tables: `projects`, `project_phase_events`, `project_memberships`,
`project_capabilities`, `project_role_capabilities`, `delegations`, `project_people`
(db/006, db/009). Never modify them.

## Screens

| Screen id | Canonical URL | Purpose |
|---|---|---|
| `project-add` | `/organizations/{organization}/projects/new` | Start a project |
| `project-view` | `/p/{project}` | Overview: phase, the readiness checks of the current phase (from the project's methodology version) with met and unmet, people, and placeholders for later slices |
| `project-edit` | `/p/{project}/edit` | Name, summary, iteration length, timezone |
| `project-people` | `/p/{project}/people` | Tabs: Roles, Delegations, People named |
| `membership-add` | `/p/{project}/people/new` | Give a member a role |
| `delegation-add` | `/p/{project}/delegations/new` | Lend a capability |
| `project-phase` | `/p/{project}/phase` | Move to the next phase |

## Project form
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| name | text | yes | 1 to 160 | `project-form-field-name` |
| project_key | text | on add | `^[A-Z][A-Z0-9]{1,9}$`, unique in the organization, fixed after creation | `project-form-field-project-key` |
| summary | textarea | no | | `project-form-field-summary` |
| iteration_length_days | number | yes | 1 to 60, default from `app_settings` | `project-form-field-iteration-length-days` |
| timezone | select | yes | a valid zone | `project-form-field-timezone` |
| lock_version | hidden | edit only | | `project-form-field-lock-version` |

On creation, in one transaction: the project at phase `discovery` with the newest
`methodology_versions.version`; the creator as `implementation_lead`; the empty Charter,
Blueprint, Definition of Done and inference policy rows (later slices fill them); the
project's `questions` and `decisions` copied from the methodology document (slice 5 and 6
show them).

## Roles tab
- Table: member, role (the methodology's name), module or "whole project", since, granted
  by, revoke ✕. A banner when the project has no System Owner: "No System Owner yet. The
  project cannot leave Discovery until one is named and has signed in."
- Membership form: member (record picker: live members of the organization, humans only for
  every role), project_role (select of the eight), module (record picker, optional; shown
  for process_owner, sme, engineer). ids `membership-form-field-member`, `-project-role`,
  `-module`.
- Revoking the last System Owner is refused by the database; the handler turns that into
  "Transfer ownership first" and offers `ownership_transfer`.

## Delegations tab
- Table: from, to, capability (its description), module, limits, from date, until, state
  (active / not yet / expired / revoked), revoke ✕.
- Form: recipient (record picker: project members, humans), capability (select of the
  caller's own delegable capabilities only), module, limits, starts_at, expires_at. ids
  `delegation-form-field-recipient`, `-capability`, `-module`, `-limits`, `-starts-at`,
  `-expires-at`.

## People named tab
- `project_people`: name, title, side, stake, account (yes with the member, or "not
  invited"). Add and edit inline. Inviting is out of scope here.

## Phase screen
- The current phase's `ready_when` checks, each with a met / not met control and a note; a
  reason field; a confirm. Moving on with unmet checks is allowed and recorded as such:
  phases do not prevent revisiting or proceeding, they make the standing visible (2.3).

## Files (exactly these)
- `html/projects/form.php` · `save.php` · `view.php` · `phase.php`
- `html/people/index.php` · `form.php` · `save.php` · `revoke.php` · `transfer.php` · `person.php`
- `html/delegations/form.php` · `save.php` · `revoke.php`
- `app/features/projects/queries.php` · `app/features/people/queries.php` ·
  `app/features/delegations/queries.php` · `app/features/projects/context.php`
- `app/views/projects/…`, `app/views/people/…`, `app/views/delegations/…` in the exemplar's
  set

## Query functions (signatures fixed)
- `project_context(PDO, string $key): array` — resolves `/p/{project}` within the caller's
  memberships; throws `NotFound` otherwise. Every project screen starts with it.
- `can(PDO, int $projectId, string $capability, ?int $moduleId = null): bool` — one call to
  `skilliks_can()`; `require_capability()` wraps it and logs `authorization.refuse`.
- `find_my_projects(PDO, string $search = '', int $page = 1): array`
- `create_project(PDO, int $organizationId, string $key, string $name, array $fields, int $actorId): array`
- `update_project(PDO, int $id, array $fields, int $lockVersion, int $actorId): array`
- `change_phase(PDO, int $projectId, string $toPhase, array $checks, ?string $reason, int $actorId): array`
- `find_memberships(PDO, int $projectId): array` · `add_membership(PDO, int $projectId, int $memberId, string $role, ?int $moduleId, int $actorId): array` · `revoke_membership(PDO, int $id, int $actorId): bool` · `transfer_ownership(PDO, int $projectId, int $toMemberId, int $actorId): array`
- `find_delegations(PDO, int $projectId): array` · `grant_delegation(PDO, int $projectId, int $grantorId, int $recipientId, string $capability, ?int $moduleId, ?string $limits, string $startsAt, ?string $expiresAt): array` · `revoke_delegation(PDO, int $id, int $actorId): bool`
- `find_people(PDO, int $projectId, string $search = ''): array` · `save_person(PDO, int $projectId, ?int $id, array $fields, int $actorId): array`

## Handlers
As the manifest's section "Project, people and authority". `delegation_grant` refuses a
capability the grantor does not hold or that is not `delegable`. Every handler checks
`skilliks_project_writable()` first: a frozen or transferred project is read-only.

## Activity log events
`project.create`, `project.update`, `project.phase_change`, `membership.add`,
`membership.revoke`, `ownership.transfer`, `delegation.grant`, `delegation.revoke`,
`person.save`, `screen.view`, `authorization.refuse`.

## Status vocabulary mapping
discovery → info; foundation → warning; implementation → success; operation → dark;
archived → secondary.

## Proof (tests/phase3/projects.sh)
- AT-01 for projects: a guessed key, a search and a post from another organization's member
  return not found and change nothing.
- A consultant who is a member of the organization but not the project cannot open it.
- A process owner limited to one module is refused a capability on another.
- A delegation gives its capability from `starts_at` to `expires_at` and not after
  revocation; a revoked delegate's next action is refused (AT-17's rule).
- The last System Owner cannot be revoked; transfer works.

## Out of scope for this slice
- Discovery, Charter and Blueprint screens. Inviting people without an account. Archiving.

## Open Questions
- (none)
