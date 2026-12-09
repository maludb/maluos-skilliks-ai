-- 011: the application portfolio (APP-01, APP-02) and the installation plan (INS-01 to INS-03).
--
-- provenance: all new. The kernel's application_catalog is the kernel's own and has no versions or
-- dependencies (docs/m0-platform-inventory.md, section 3); an application may not read the kernel's
-- database. catalog_applications is the consultant-maintained list APP-01 allows, with provenance.
BEGIN;

-- Global, not tenant data: the library of MaluOS Business applications a project can select from.
CREATE TABLE catalog_applications (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid          uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    catalog_key   text NOT NULL CHECK (catalog_key ~ '^[a-z][a-z0-9_-]{0,39}$'),
    name          text NOT NULL,
    version       text NOT NULL DEFAULT '',
    description   text,
    business_area text,
    repository    text,
    depends_on    text[] NOT NULL DEFAULT '{}',           -- catalog keys, as declared; nothing is inferred (APP-02)
    expert_agent  text,                                   -- the module agent the application ships, if it declares one
    source        text NOT NULL CHECK (source IN ('consultant', 'kernel', 'manifest')),   -- consultant = hand-kept, labelled so (APP-01)
    provenance    text NOT NULL,                          -- where the entry came from and when it was checked
    retired_at    timestamptz,
    created_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (catalog_key, version)
);
CREATE TRIGGER catalog_applications_touch BEFORE UPDATE ON catalog_applications FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- A module of the project: a selected application with its owner, SME and scope. Selection is not
-- evidence of installation; state moves to installed only from a recorded check.
CREATE TABLE project_modules (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    catalog_application_id bigint REFERENCES catalog_applications(id) ON DELETE SET NULL,
    module_key      text NOT NULL CHECK (module_key ~ '^[a-z][a-z0-9_-]{0,39}$'),
    name            text NOT NULL,
    selected_version text,
    installed_version text,
    state           text NOT NULL DEFAULT 'selected' CHECK (state IN ('considered', 'selected', 'installed', 'verified', 'dropped')),
    process_owner_person_id bigint,
    sme_person_id   bigint,
    scope           text,
    out_of_scope    text,
    replaces_system_id bigint,
    sort_order      integer NOT NULL DEFAULT 0,           -- the order the applications are taken up in
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (process_owner_person_id, project_id) REFERENCES project_people (id, project_id),
    FOREIGN KEY (sme_person_id, project_id) REFERENCES project_people (id, project_id),
    FOREIGN KEY (replaces_system_id, project_id) REFERENCES retained_systems (id, project_id),
    UNIQUE (project_id, module_key),
    UNIQUE (id, project_id)
);
CREATE TRIGGER project_modules_touch BEFORE UPDATE ON project_modules FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- A dependency between two modules of the project; `unresolved` when the needed application is not selected.
CREATE TABLE module_dependencies (
    module_id       bigint NOT NULL,
    project_id      bigint NOT NULL,
    needs_catalog_key text NOT NULL,
    needs_module_id bigint,
    PRIMARY KEY (module_id, needs_catalog_key),
    FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (needs_module_id, project_id) REFERENCES project_modules (id, project_id) ON DELETE SET NULL
);

-- The module columns declared earlier now get their foreign keys.
ALTER TABLE project_memberships ADD CONSTRAINT project_memberships_module_fk FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id);
ALTER TABLE delegations ADD CONSTRAINT delegations_module_fk FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id);
ALTER TABLE review_requests ADD CONSTRAINT review_requests_module_fk FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id);
ALTER TABLE integrations ADD CONSTRAINT integrations_module_fk FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id);

-- The installation plan: input to the installer and the operator, never executable script (INS-01).
-- Each revision's content names the approved architecture and inference revisions it rests on, the
-- applications and versions, prerequisites and unresolved blockers.
CREATE TABLE installation_plans (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    environment_id  bigint NOT NULL,
    current_revision_id  bigint,
    approved_revision_id bigint,
    state           text NOT NULL DEFAULT 'draft' CHECK (state IN ('draft', 'approved', 'in_progress', 'verified', 'superseded')),
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (environment_id, project_id) REFERENCES environments (id, project_id),
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (approved_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (id, project_id)
);
CREATE TRIGGER installation_plans_touch BEFORE UPDATE ON installation_plans FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- What was actually checked in the target environment (INS-03). An imported plan stays planned until
-- a check is recorded here.
CREATE TABLE installation_checks (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    plan_id         bigint NOT NULL,
    revision_id     bigint NOT NULL,                      -- the plan revision the check was made against
    module_id       bigint,
    check_key       text NOT NULL,                        -- kernel_health, sign_in, backup_restore, module_installed ...
    outcome         text NOT NULL CHECK (outcome IN ('pass', 'fail', 'blocked', 'not_run')),
    versions        jsonb NOT NULL DEFAULT '{}'::jsonb,
    detail          text,                                 -- failure details, sanitized
    method          text NOT NULL CHECK (method IN ('manual', 'automated')),
    executed_by     bigint REFERENCES members(id) ON DELETE SET NULL,
    executed_at     timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (plan_id, project_id) REFERENCES installation_plans (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id)
);
CREATE INDEX installation_checks_plan_idx ON installation_checks (plan_id, executed_at DESC);

GRANT SELECT, INSERT, UPDATE ON catalog_applications TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON project_modules, module_dependencies, installation_plans TO skilliks_rw;
GRANT SELECT, INSERT ON installation_checks TO skilliks_rw;

COMMIT;
