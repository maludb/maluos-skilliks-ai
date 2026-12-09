# Build spec: My Work and notifications (slice 4)

Exemplar to replicate: organizations (list screen). Specification: UX-01, UX-07.

Schema tables: `notifications`, `notification_prefs`, `notification_outbox`,
`review_requests`, `outbox_events` (db/007, db/008). Never modify them.

## Screens

| Screen id | Canonical URL | Purpose |
|---|---|---|
| `my-work` | `/` | Everything waiting for the caller, across projects, grouped: To decide; To review or test; To answer; Blocked on me; Coming up |
| `notification-list` | `/notifications` | The inbox: unread first; filter by project and kind |
| `notification-prefs` | `/notifications/preferences` | Which kinds also arrive by email |

## My Work
- A row is: what is asked (linked to the record's screen), the project, **why it matters**
  (the request's `why`), who asked, due date, age. Responsible person shown when it is a
  role and not the caller alone.
- Sources in this slice: open `review_requests` addressed to the caller or to a role the
  caller holds on that project (and module). Later slices add sources through one registry,
  `app/features/my_work/sources.php` (`my_work_register('questions', fn …)`): unanswered
  questions assigned (slice 5), decisions awaiting (6), tests assigned and acceptance (14),
  flags the caller is responsible for (12), iteration and release dates (13, 15).
- Empty: "Nothing is waiting for you." Never a spinner that waits on an agent (NFR-03).

## Notifications
- `notify(PDO, int $memberId, string $kind, string $title, array $opts): void` — `opts`:
  body, record_type, record_id, organization_id, project_id, why, action_url, dedupe_key.
  One row per (member, dedupe_key); a second call updates nothing. When the member's
  preferences include the kind and email is enabled, a `notification_outbox` row too.
- A notification is only ever created for a member of the project it concerns.
- The header shows the unread count; opening a notification marks it read.
- `bin/outbox.php` (the `skilliks-outbox` timer): sends queued email through MaluMail when
  a key is configured, otherwise marks it `skipped`; delivers `outbox_events`. At-least-once,
  with back-off; a failure is visible on `/settings/health`.

## Preferences form
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| email_enabled | switch | no | | `notification-prefs-form-field-email-enabled` |
| kinds[] | checkboxes of the notification kinds | no | | `notification-prefs-form-field-kind-{kind}` |

## Files (exactly these)
- `html/index.php` · `html/notifications/index.php` · `read.php` · `preferences.php` · `preferences-save.php`
- `app/features/my_work/queries.php` · `sources.php` · `app/features/notifications/queries.php`
- `app/views/my_work/page.php` · `partials/group.php` · `row.php`; `app/views/notifications/page.php` · `partials/table.php` · `row.php` · `preferences.php`
- `bin/outbox.php`

## Query functions (signatures fixed)
- `find_my_work(PDO, int $memberId, ?int $projectId = null): array` — grouped rows
- `find_notifications(PDO, int $memberId, array $filters = [], int $page = 1): array`
- `mark_notification_read(PDO, int $id, int $memberId): bool` · `mark_all_read(PDO, int $memberId, ?int $projectId): int`
- `find_notification_prefs(PDO, int $memberId): array` · `save_notification_prefs(PDO, int $memberId, bool $emailEnabled, array $kinds): array`

## Activity log events
`notification.read`, `notification_prefs.save`, `screen.view`.

## Proof (tests/phase3/my-work.sh)
- A review requested of the role `system_owner` appears for each System Owner of that
  project and for nobody else; a member of another organization holding the same role in
  their own project does not see it.
- The same cause notified twice: one row.
- With no mail key and no inference configured, My Work loads and every action on it works.

## Out of scope for this slice
- SMS. External chat delivery (LATER in the specification).

## Open Questions
- (none)
