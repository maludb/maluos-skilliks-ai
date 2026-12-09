# maluos-skilliks-ai

Skilliks AI is the MaluOS Implementation Manager: it carries a small to mid-sized company from
consultant-hosted discovery into a customer-controlled MaluOS implementation and on into
continuous improvement.

- **The authority is two documents from the owner:** `docs/maluos-implementation-methodology.md`
  (the method) and `docs/maluos-implementation-manager.md` (the build specification: requirement
  ids, acceptance tests AT-01 to AT-22, milestones M0 to M6). Do not edit them; where anything
  else disagrees, they win. `docs/plan.md` holds only the state of the build, the owner's
  decisions and the open questions. Read all three first.
- **Use the specification's vocabulary:** System Owner, Business Process Owner, SME,
  Implementation Lead, Iteration (there is no Sprint entity), Backlog Item, Release. Cite the
  requirement id (BLG-05, XFR-03) in code comments, tests and commits that implement one.
- **Decided:** skilliks.ai is the consultant mode; the tenant is the customer organization and
  consultants hold memberships per customer and project; the customer's people sign in and
  approve for themselves, nobody approves on another's behalf; it is a MaluOS application
  (PHP, HTMX, PostgreSQL, the `maludb-os-integration` contract).
- **Do not invent kernel interfaces** (specification section 1). Check the platform inventory
  in `docs/m0-platform-inventory.md` and the kernel source before integrating; a mock adapter
  is labelled as one and never counts as done.
- **The seed methodology is data.** The discovery questionnaire, its decisions, the project
  phases and the Definition of Done live in `methodology/` (format:
  `docs/methodology-format.md`). A new question or decision is an edit there, never code. Run
  `bin/skilliks validate` after every edit. State machines and approval rules are code.
- **Ids are permanent.** An area `key`, a question `id` and a decision `id` are what stored
  answers hang on. Reword freely; never rename or reuse an id.
- **The questions, decisions and readiness checks are a draft** the owner has not reviewed.
- **Test:** `python3 -m unittest discover -s tests`. A new validator rule gets a test in
  `tests/test_methodology.py` that breaks the shipped methodology in that one way.
- **The build follows `htmx-php-builder`'s fixed order**, with an owner checkpoint after each
  phase; `docs/plan.md` ("Where the build stands") says which phase is open. Catalog key
  `skilliks`; design in `docs/skilliks-design.md`; every screen and action in
  `docs/skilliks-action-manifest.md`; every read tool in `docs/skilliks-mcp-tool-surface.md`;
  one build spec per slice in `docs/build-specs/`.
- **The schema is approved as a whole** (`db/`, 17 migrations; the owner, 2026-12-09).
  Changing it during a slice is exceptional and needs the owner's word. `tests/phase1/run.sh` loads it into a scratch
  database (needs sudo to postgres) and checks the rules it enforces; run it after any change
  to `db/`. Every table's provenance (reuse or new) is in its migration's header.
- **Three things are never bypassed in code:** every query goes through a membership
  (`skilliks_in_project`, `skilliks_can`); an approval is written only by `record_approval`
  against the revision shown; a status changes only through its transition function.
- GitHub: `maludb/maluos-skilliks-ai`, public. Nothing goes under `github.com/maluos` (not
  ours). `docs/claude-log/` is session transcripts and is not committed.

## The development kernel (the MaluOS build host, set up 2026-12-09)

- The packaged kernel (`maludb-os-core`, `maludb-api`, `maluos-firstboot`) provisioned by
  `/etc/maluos/firstboot.yaml`: domain `skilliks.test` over http, names on loopback in
  `/etc/hosts` (`os.`, `app.`, the bare name). Kernel API `http://127.0.0.1:8080/api/v1/health`,
  code `/var/www`, applications under `/srv/apps/<catalog_key>`. No other application is
  installed (`apps.install: []`).
- Super-admin `admin@skilliks.test`; the password is in
  `/var/lib/maluos/secrets/business-os/admin-password` (root only; never print it).
- No model key is set, so no agent can run there yet.
- **The application is installed there** (2026-12-09): `http://skilliks.skilliks.test`,
  `/srv/apps/skilliks`, database `skilliks_skilliks`, kernel application id 27. Upgrade it with
  `sudo git -C /srv/apps/skilliks pull` then
  `sudo php /var/www/bin/app_install.php apply /home/maludb/maluos-skilliks-ai --by admin@skilliks.test --domain skilliks.test`.
  The installer's `plan` is NOT read-only on this kernel version: it creates the roles and an
  empty database. It refuses to register while a declared endpoint does not answer, so
  `maludb-os.json` declares only what is built (`docs/build-specs/registration-held-back.md`).
- **Tests:** `tests/phase1/run.sh` (schema rules) and `tests/phase2/run.sh` (sign-on and shell,
  no kernel needed) use scratch databases and need sudo to postgres. `tests/phase2/browser.mjs`
  drives the shell in a headless browser; run it after any change to the layout. `php -S` needs
  `-t html` with `tests/router.php`, which mirrors `deploy/apache-skilliks.conf`: change both.
- The builder plugins are clones in `~/htmx-php-builder` and `~/maludb-os-integration`,
  installed in Claude Code at user scope. Build with `htmx-php-builder`'s `new-app` and
  `os-application`; install beside the kernel with `maludb-os-integration`'s `os-install`.
