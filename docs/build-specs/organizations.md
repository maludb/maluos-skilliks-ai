# Build spec: organizations slice (slice 1, the exemplar)

Built by the planning-class model; every later slice is built "exactly like the
organizations slice". Specification: 2.1, IAM-01, IAM-03, decision 8 (organizations are
enrolled by hand). Proves AT-01 for this entity.

Schema tables: `customer_organizations`, `organization_members` (db/006). Never modify them.

## Screens

| Screen id | Canonical URL | Purpose |
|---|---|---|
| `organization-list` | `/organizations` | The organizations the caller belongs to. An administrator sees every organization's name and status, and nothing inside one they do not belong to |
| `organization-add` | `/organizations/new` | Enrol a customer organization and name its first consultant |
| `organization-edit` | `/organizations/{id}/edit` | The same form, pre-filled |
| `organization-view` | `/organizations/{id}` | Tabs: Projects (slice 2 fills it), People |

## List screen
- Columns, in order: Name → `name` (link to view); Projects → count; People → count of live
  members; Status → `status` (dot and badge); Since → `created_at` (medium date).
- Search matches: `name`, `legal_name`, `slug`; sort allowlist: `name`, `created_at`;
  page size 25. Row link target: `organization-view`.
- Empty state: "You do not belong to any organization yet." For an administrator: a button
  to enrol one.

## Form
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| name | text | yes | 1 to 160 | `organization-form-field-name` |
| legal_name | text | no | | `organization-form-field-legal-name` |
| slug | text | yes | `^[a-z0-9][a-z0-9-]{1,39}$`, unique; suggested from the name; fixed after creation | `organization-form-field-slug` |
| first_consultant | record picker (source `members`, active humans) | on add only | must hold the `consultant` kernel role | `organization-form-field-first-consultant` |
| status | select | edit only | active / suspended / archived | `organization-form-field-status` |
| retention_note | textarea | no | | `organization-form-field-retention-note` |
| lock_version | hidden | edit only | stale → refused with the current values | `organization-form-field-lock-version` |

## People tab (`organization-view`)
- Table: member (name, external marked), kind (customer / consultant), manager (yes/no),
  since, remove ✕ (`hx-confirm`).
- Add row: record picker of active members not already in the organization, kind select,
  manager checkbox. ids `organization-member-form-field-member`, `-kind`, `-can-manage`.

## Files (exactly these)
- `html/organizations/index.php` · `form.php` · `save.php` · `view.php`
- `html/organizations/members/save.php` · `remove.php`
- `app/features/organizations/queries.php`
- `app/views/organizations/page.php` · `view.php` · `partials/table.php` · `row.php` ·
  `form.php` · `saved.php` · `members.php`

## Query functions (signatures fixed)
- `find_organizations(PDO, string $search = '', string $sort = 'name', int $page = 1): array`
  — the caller's organizations; for *installation.admin*, all, with `is_member` on each row
- `find_organization(PDO, int $id): ?array` — NULL unless the caller is a member, or an
  administrator (who then gets name, slug, status and counts only)
- `enrol_organization(PDO, string $name, ?string $legalName, string $slug, int $firstConsultantId, int $actorId): array`
- `update_organization(PDO, int $id, array $fields, int $lockVersion, int $actorId): array`
  — throws `StaleRecord` with the current row
- `find_organization_members(PDO, int $organizationId): array`
- `add_organization_member(PDO, int $organizationId, int $memberId, string $kind, bool $canManage, int $actorId): array`
- `remove_organization_member(PDO, int $organizationId, int $memberId, int $actorId): bool`
  — sets `removed_at`; refused while the member holds a live project membership there

## Handlers
- `save.php` add (`organization_enrol`): `require_right('organization.enrol')`, human only;
  one transaction: the organization, the first consultant as a member with `can_manage`,
  `log_activity('organization.enrol')`, the outbox event.
- `save.php` edit (`organization_update`): the caller is a member with `can_manage`;
  `lock_version` checked; `log_activity('organization.update', before, after)`.
- `members/save.php` (`organization_member_add`) and `members/remove.php`
  (`organization_member_remove`): a member with `can_manage`, human only.
- Every refusal logs `authorization.refuse` and answers "not found" for an organization the
  caller cannot see (API-03).

## Action manifest entries
Screens `organization-list`, `organization-add`, `organization-edit`, `organization-view`;
actions `organization_enrol`, `organization_update`, `organization_member_add`,
`organization_member_remove`, as the manifest has them.

## Activity log events
`organization.enrol`, `organization.update`, `organization_member.add`,
`organization_member.remove`, `screen.view`, `authorization.refuse`.

## Status vocabulary mapping
active → success; suspended → warning; archived → secondary.

## Proof (tests/phase3/organizations.sh)
- Bob (organization B) requests `/organizations/{A}`, searches for A's name, and posts to
  A's `save.php`: not found each time, nothing changed, three `authorization.refuse` rows.
- The administrator enrols an organization and can then not open its People tab.
- Two edits from the same `lock_version`: the second is refused and shown the first's values.
- The same enrol request twice with one idempotency key: one organization.

## Out of scope for this slice
- Projects (slice 2). Inviting a person who has no kernel account (open question 7 of the
  plan). Deleting an organization: there is no delete, only archived.

## Open Questions
- (none)
