-- 010: the two living records of an implementation (methodology 7; DIS-04, ARC-01, ARC-02) and what
-- the Blueprint is made of: sites, components, environments, retained systems, integrations, and what
-- was observed, kept apart from what was approved.
--
-- provenance: all new. The kernel has locations and estate nodes for ITS installation; these describe
-- a customer's planned system, before that installation exists, and move with the project. `sites`
-- exists in txtSchedules and the ledger as a MIRROR of the kernel's site scopes (a different concept),
-- so ours is customer_sites.
BEGIN;

-- One per project. The content of each revision is the Charter template's fields (methodology 8, A).
CREATE TABLE charters (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL UNIQUE,
    current_revision_id  bigint,
    approved_revision_id bigint,
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (approved_revision_id, project_id) REFERENCES content_revisions (id, project_id)
);
CREATE TRIGGER charters_touch BEFORE UPDATE ON charters FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- One per project. A revision is a snapshot of the design below, taken when it is proposed for
-- approval; an approved revision stays as it was (ARC-02) while the working design moves on.
CREATE TABLE blueprints (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL UNIQUE,
    profile         text CHECK (profile IN ('cloud', 'hybrid', 'local_ai_cloud_escalation')),   -- ARC-01
    current_revision_id  bigint,
    approved_revision_id bigint,
    last_verified_at timestamptz,
    last_verified_by bigint REFERENCES members(id) ON DELETE SET NULL,
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (approved_revision_id, project_id) REFERENCES content_revisions (id, project_id)
);
CREATE TRIGGER blueprints_touch BEFORE UPDATE ON blueprints FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE customer_sites (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    name            text NOT NULL,
    location        text,
    people          integer CHECK (people IS NULL OR people >= 0),
    has_server_room boolean,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (project_id, name),
    UNIQUE (id, project_id)
);
CREATE TRIGGER customer_sites_touch BEFORE UPDATE ON customer_sites FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE environments (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    kind            text NOT NULL CHECK (kind IN ('development', 'test', 'production')),
    name            text NOT NULL,
    address         text,                                 -- the URL, once it exists
    deployment_method text,
    is_management_workspace boolean NOT NULL DEFAULT false,   -- where this application itself lives; never a disposable database (2.1)
    state           text NOT NULL DEFAULT 'planned' CHECK (state IN ('planned', 'installed', 'verified', 'retired')),
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (project_id, name),
    UNIQUE (id, project_id)
);
CREATE TRIGGER environments_touch BEFORE UPDATE ON environments FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- A machine or service of the planned system. expected is the design; what is found goes to observations.
CREATE TABLE components (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    environment_id  bigint,
    site_id         bigint,
    name            text NOT NULL,
    role            text NOT NULL CHECK (role IN ('kernel_server', 'database_server', 'application_server', 'inference_node', 'desk', 'other')),
    placement       text NOT NULL CHECK (placement IN ('on_premises', 'cloud')),
    provider        text,                                 -- the cloud provider or who supplies the machine
    ready_by        date,
    expected        jsonb NOT NULL DEFAULT '{}'::jsonb,   -- cpu, memory, storage, os, versions: the planned configuration
    notes           text,
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (environment_id, project_id) REFERENCES environments (id, project_id),
    FOREIGN KEY (site_id, project_id) REFERENCES customer_sites (id, project_id),
    UNIQUE (project_id, name),
    UNIQUE (id, project_id)
);
CREATE TRIGGER components_touch BEFORE UPDATE ON components FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- What someone or something actually saw, with who and how. It never overwrites the design; a
-- difference is drift, shown beside the approved revision (ARC-02, INS-03, REL-03).
CREATE TABLE observations (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    environment_id  bigint,
    component_id    bigint,
    subject         text NOT NULL,                        -- what was looked at: "PostgreSQL version", "backup restore"
    observed        jsonb NOT NULL,
    matches_design  boolean,                              -- NULL = not compared
    method          text NOT NULL CHECK (method IN ('manual', 'automated')),   -- a manual claim is labelled manual
    source          text,                                 -- the script, callback or person's note
    observed_by     bigint REFERENCES members(id) ON DELETE SET NULL,
    observed_at     timestamptz NOT NULL DEFAULT now(),
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (environment_id, project_id) REFERENCES environments (id, project_id),
    FOREIGN KEY (component_id, project_id) REFERENCES components (id, project_id)
);
CREATE INDEX observations_project_idx ON observations (project_id, observed_at DESC);
CREATE INDEX observations_component_idx ON observations (component_id, observed_at DESC);

-- An existing system of the customer's (methodology step 6).
CREATE TABLE retained_systems (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    name            text NOT NULL,
    vendor          text,
    fate            text NOT NULL CHECK (fate IN ('replace', 'keep_and_integrate', 'keep_untouched', 'retire')),
    owner_person_id bigint,
    notes           text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (owner_person_id, project_id) REFERENCES project_people (id, project_id),
    UNIQUE (project_id, name),
    UNIQUE (id, project_id)
);
CREATE TRIGGER retained_systems_touch BEFORE UPDATE ON retained_systems FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- One exchange of one kind of data with a retained system. module_id's FK is added in db/011.
CREATE TABLE integrations (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    system_id       bigint NOT NULL,
    module_id       bigint,
    data_category   text NOT NULL,                        -- customers, items, invoices
    authority       text NOT NULL CHECK (authority IN ('retained_system', 'maluos', 'undecided')),   -- which side owns the data
    direction       text NOT NULL CHECK (direction IN ('into_maluos', 'out_of_maluos', 'both')),
    method          text CHECK (method IN ('api', 'files', 'database', 'manual', 'unknown')),
    timing          text,
    mappings        jsonb NOT NULL DEFAULT '[]'::jsonb,
    reconciliation  text,
    failure_policy  text,
    monitoring      text,
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (system_id, project_id) REFERENCES retained_systems (id, project_id) ON DELETE CASCADE,
    UNIQUE (id, project_id)
);
CREATE INDEX integrations_system_idx ON integrations (system_id);
CREATE TRIGGER integrations_touch BEFORE UPDATE ON integrations FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

GRANT SELECT, INSERT, UPDATE, DELETE ON charters, blueprints, customer_sites, environments, components, retained_systems, integrations TO skilliks_rw;
GRANT SELECT, INSERT ON observations TO skilliks_rw;

COMMIT;
