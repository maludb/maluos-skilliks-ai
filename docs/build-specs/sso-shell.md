# Build spec: sign-on, shell and My Work (slice 0)

Built by the planning-class model (builder Phase 2). Not a slice to replicate: it is the
ground every slice stands on. Specification: IAM-01, UX-01, UX-02, UX-06, INS-02, NFR-05.
Proves AT-04.

Schema tables: `members`, `departments`, `department_members`, `directory_sync_state`,
`sso_nonces`, `member_sessions`, `activity_log`, `app_settings`, `skilliks_*` (db/001 to 005);
`methodology_versions` (db/009); `instance_identity` (db/017). Never modify them.

## What it delivers
- `/sso` and `/sso/logout` from the contract's `php-sign-on-kit.md`: two signatures, TTL,
  audience, single-use nonce; the mirror row and `members.roles` written from the claims; the
  application's own hardened session. No login form anywhere.
- The per-request guard: a session, an active mirrored member with a capability, and
  `app.member_id` set on the connection before any query.
- `bin/directory_sync.php` and its timer; `bin/dev_handoff.php` and `bin/dev_directory.json`
  for proving sign-on with no kernel.
- The shell from the design system: sidebar, header with the application switcher, the HTMX
  content target, the command bar stub, the form guard, the record picker (empty sources).
- `config/.env` read by PHP; `deploy/` templates; `/api/v1/health` answering liveness, the
  migration version and queue depth.
- **Installation is idempotent** (INS-02): `bin/seed.php` loads `methodology/` into
  `methodology_versions` once per version, creates the instance identity once, and changes
  nothing on a second run. No inference provider is needed for any of it.

## Screens

| Screen id | Canonical URL | Purpose |
|---|---|---|
| `my-work` | `/` | The landing page. In this slice: the person's projects (none yet) and an empty "Nothing is waiting for you". Slice 4 fills it |
| `settings` | `/settings` | The one row of `app_settings`, for *installation.admin* |
| `tokens` | `/settings/tokens` | The person's own MCP tokens (HR's screen, copied) |
| `health` | `/settings/health` | Migration version, directory sync state, outbox depth, failed tasks |

## Navigation (stubs for every planned area, so the shell looks finished)
- Outside a project: My Work, Organizations, Catalog, Settings (by right).
- Inside a project (`/p/{project}/…`): Overview; Discovery and Blueprint; Backlog;
  Iterations; Validation and Releases; Applications and Agents; Knowledge. A stub renders
  the page header and "Built in slice N".
- The project switcher in the page header lists the caller's projects only.

## Settings form
| Field | Input | Required | Rule | id |
|---|---|---|---|---|
| mode | select | yes | consultant / customer; changing it is refused once an organization exists | `settings-form-field-mode` |
| display_name | text | yes | 1 to 60 | `settings-form-field-display-name` |
| timezone | select | yes | a valid zone | `settings-form-field-timezone` |
| iteration_length_days | number | yes | 1 to 60 | `settings-form-field-iteration-length-days` |
| attachment_max_bytes | number (MB in the UI) | yes | > 0 | `settings-form-field-attachment-max-mb` |

## Activity log events
`session.start`, `session.end`, `screen.view` (every screen, with `after.screen`),
`settings.save`, `mcp_token.mint`, `mcp_token.revoke`, `authorization.refuse` (every refused
gate, with the capability asked for: the source of activity question 25).

## Proof (tests/phase2/run.sh)
- A hand-off signed the kernel's way signs a person in; the same token a second time is
  refused; a wrong audience is refused; an unknown member id is refused.
- A request with no session reaches no screen and no row.
- Sign-out from the kernel ends every session of the member.
- `bin/seed.php` twice: one `methodology_versions` row, one instance identity (AT-04).
- `sudo php /var/www/bin/app_install.php plan <repo>` reads `maludb-os.json` without error on
  the development kernel.
- 375 px: navigation collapses, no horizontal scroll.

## Out of scope for this slice
- Any organization, project or record screen. Email. The MCP servers (builder Phase 4).

## Open Questions
- (none)
