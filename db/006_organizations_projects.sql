-- 006: the tenant boundary and who may do what inside it (specification 2.1, IAM-01 to IAM-04).
--
-- provenance:
--   customer_organizations  new. Help Desk's `organizations` is support's view of a customer's company;
--                           this is the security boundary, a different concept, so a different name
--                           (the owner, decision 18).
--   organization_members    new. Compared with Spaces' space_members: same idea (a member of a container),
--                           but dated and with a kind; nothing matched closely enough to copy.
--   projects                new. Projects' `projects` is a delivery project of the business (owned data,
--                           with boards and workflows); an implementation project has a phase, a
--                           methodology version and an authority generation.
--   project_memberships     new. Compared with Projects' project_team: one row per person and ROLE and
--                           optional module here, because a person holds several roles (methodology 3).
--   project_capabilities, project_role_capabilities, delegations, project_phase_events   new.
--
-- Every project-owned table in the later files carries organization_id and project_id with a composite
-- foreign key to projects (id, organization_id), so a row cannot name a project of another
-- organization (invariant 1). Every such row has a uuid: its identity across installations (XFR-01).
BEGIN;

CREATE TABLE customer_organizations (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid          uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    name          text NOT NULL CHECK (length(name) BETWEEN 1 AND 160),
    legal_name    text,
    slug          text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9][a-z0-9-]{1,39}$'),
    status        text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'suspended', 'archived')),
    retention_note text,                                  -- the customer-approved retention policy (XFR-06)
    lock_version  integer NOT NULL DEFAULT 1,
    created_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE TRIGGER customer_organizations_touch BEFORE UPDATE ON customer_organizations FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- Who belongs to an organization. A consultant is assigned to each customer explicitly (IAM-03).
CREATE TABLE organization_members (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL REFERENCES customer_organizations(id) ON DELETE CASCADE,
    member_id       bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    kind            text NOT NULL CHECK (kind IN ('customer', 'consultant')),
    can_manage      boolean NOT NULL DEFAULT false,       -- may add and remove this organization's members
    added_by        bigint REFERENCES members(id) ON DELETE SET NULL,
    added_at        timestamptz NOT NULL DEFAULT now(),
    removed_at      timestamptz,                          -- dated, never erased
    removed_by      bigint REFERENCES members(id) ON DELETE SET NULL
);
CREATE UNIQUE INDEX organization_members_live ON organization_members (organization_id, member_id) WHERE removed_at IS NULL;
CREATE INDEX organization_members_member_idx ON organization_members (member_id) WHERE removed_at IS NULL;

CREATE TABLE projects (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid             uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id  bigint NOT NULL REFERENCES customer_organizations(id) ON DELETE RESTRICT,
    project_key      text NOT NULL CHECK (project_key ~ '^[A-Z][A-Z0-9]{1,9}$'),   -- readable; kept across a handoff
    name             text NOT NULL CHECK (length(name) BETWEEN 1 AND 160),
    summary          text,
    phase            text NOT NULL DEFAULT 'discovery'
                     CHECK (phase IN ('discovery', 'foundation', 'implementation', 'operation', 'archived')),   -- 2.3
    methodology_version integer NOT NULL,                 -- the seed version the project started with
    iteration_length_days smallint NOT NULL DEFAULT 14 CHECK (iteration_length_days BETWEEN 1 AND 60),
    timezone         text NOT NULL DEFAULT 'UTC',
    next_item_number integer NOT NULL DEFAULT 1,          -- the next backlog item's number (BLG-01)
    -- authority (specification 11): exactly one writable copy of a project exists at a time
    authority        text NOT NULL DEFAULT 'authoritative'
                     CHECK (authority IN ('authoritative', 'frozen', 'transferred_out', 'staged')),
    authority_generation integer NOT NULL DEFAULT 1,
    authoritative_instance uuid,                          -- where it lives now, when not here
    frozen_at        timestamptz,
    lock_version     integer NOT NULL DEFAULT 1,
    created_by       bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    UNIQUE (organization_id, project_key),
    UNIQUE (id, organization_id)
);
CREATE TRIGGER projects_touch BEFORE UPDATE ON projects FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- A phase change is an explicit human action with its readiness checks recorded as they stood (2.3).
CREATE TABLE project_phase_events (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    from_phase      text NOT NULL,
    to_phase        text NOT NULL,
    checks          jsonb NOT NULL DEFAULT '[]'::jsonb,   -- [{check, met, note}] at the moment of the change
    reason          text,
    by_member_id    bigint REFERENCES members(id) ON DELETE SET NULL,
    occurred_at     timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE
);
CREATE INDEX project_phase_events_project_idx ON project_phase_events (project_id, occurred_at);

-- The methodology's human roles on a project (methodology 3; specification IAM-02). A person may hold
-- several. module_id NULL = the whole project; otherwise the role is limited to that module (the FK is
-- added in db/011, where project_modules is created).
CREATE TABLE project_memberships (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    member_id       bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    project_role    text NOT NULL CHECK (project_role IN ('system_owner', 'process_owner', 'sme', 'implementation_lead',
                                                          'solution_architect', 'engineer', 'operator', 'business_user')),
    module_id       bigint,
    granted_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    granted_at      timestamptz NOT NULL DEFAULT now(),
    revoked_at      timestamptz,                          -- revocation blocks future actions, erases nothing (APR-02)
    revoked_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX project_memberships_live ON project_memberships (project_id, member_id, project_role, COALESCE(module_id, 0)) WHERE revoked_at IS NULL;
CREATE INDEX project_memberships_member_idx ON project_memberships (member_id) WHERE revoked_at IS NULL;

-- What each role may do, as data, so the rule is one join for PHP, the MCP views and the tools alike.
CREATE TABLE project_capabilities (
    capability  text PRIMARY KEY CHECK (capability ~ '^[a-z][a-z0-9_.]{0,59}$'),
    description text NOT NULL,
    human_only  boolean NOT NULL DEFAULT false,           -- never an agent, whatever it is granted (IAM-04)
    delegable   boolean NOT NULL DEFAULT false,
    sort_order  integer NOT NULL DEFAULT 0
);
CREATE TABLE project_role_capabilities (
    project_role text NOT NULL,
    capability   text NOT NULL REFERENCES project_capabilities(capability) ON DELETE CASCADE,
    PRIMARY KEY (project_role, capability)
);

INSERT INTO project_capabilities (capability, description, human_only, delegable, sort_order) VALUES
 ('project.read',            'See the project and everything in it',                                              false, false, 1),
 ('project.comment',         'Comment, submit a request, give an example',                                        false, false, 2),
 ('discovery.answer',        'Answer discovery questions',                                                        false, false, 3),
 ('discovery.review',        'Review answers, mark a question not applicable, draft decisions',                   false, false, 4),
 ('decision.approve',        'Approve or reject a decision that the System Owner owns',                           true,  true,  5),
 ('charter.approve',         'Approve the Implementation Charter',                                                true,  false, 6),
 ('architecture.draft',      'Draft and revise the Blueprint and technical approaches',                           false, false, 7),
 ('architecture.approve',    'Approve an architecture revision or an inference data boundary',                    true,  false, 8),
 ('observation.record',      'Record what was observed in an environment',                                        false, false, 9),
 ('backlog.write',           'Capture and refine backlog items',                                                  false, false, 10),
 ('backlog.assess',          'Record the assessment of an item and review an estimate',                           false, false, 11),
 ('backlog.order',           'Order the backlog and confirm priority changes',                                    true,  true,  12),
 ('iteration.manage',        'Plan, start, change the scope of and close an iteration',                           true,  false, 13),
 ('scope.authorize',         'Authorize urgent work that displaces iteration scope',                              true,  true,  14),
 ('evidence.attach',         'Attach test results and evidence',                                                  false, false, 15),
 ('readiness.attest',        'Attest technical readiness of a candidate',                                         true,  false, 16),
 ('business.test',           'Perform and record a business test',                                                true,  false, 17),
 ('business.accept',         'Accept or reject a change for the business',                                        true,  true,  18),
 ('release.prepare',         'Prepare a release and its manifest',                                                false, false, 19),
 ('release.authorize',       'Authorize a release manifest',                                                      true,  true,  20),
 ('release.execute',         'Execute and record an authorized release',                                          true,  false, 21),
 ('production.verify',       'Record production verification',                                                    true,  false, 22),
 ('knowledge.propose',       'Propose a change to a module guide',                                                false, false, 23),
 ('knowledge.approve_business',  'Approve the business content of a module guide',                                true,  true,  24),
 ('knowledge.approve_technical', 'Approve the technical procedures of a module guide',                            true,  false, 25),
 ('membership.manage',       'Add and remove project members and their roles',                                    true,  false, 26),
 ('delegation.grant',        'Delegate one of one''s own delegable capabilities',                                 true,  false, 27),
 ('project.manage',          'Change project settings and move the project to another phase',                     true,  false, 28),
 ('dod.approve',             'Approve a change to the project''s Definition of Done',                             true,  false, 29),
 ('agent.assign',            'Assign agents and set their tool scopes',                                           true,  false, 30),
 ('inference.policy',        'Set the inference policy: permitted data, providers, spend',                        true,  false, 31);

INSERT INTO project_role_capabilities (project_role, capability)
SELECT 'system_owner', c FROM unnest(ARRAY['project.read','project.comment','discovery.answer','decision.approve','charter.approve',
        'architecture.approve','backlog.write','backlog.order','scope.authorize','business.accept','release.authorize',
        'membership.manage','delegation.grant','project.manage','dod.approve','inference.policy','business.test']) c
UNION ALL SELECT 'process_owner', c FROM unnest(ARRAY['project.read','project.comment','discovery.answer','backlog.write',
        'business.test','business.accept','knowledge.approve_business','delegation.grant']) c
UNION ALL SELECT 'sme', c FROM unnest(ARRAY['project.read','project.comment','discovery.answer','backlog.write','business.test',
        'knowledge.propose','production.verify']) c
UNION ALL SELECT 'implementation_lead', c FROM unnest(ARRAY['project.read','project.comment','discovery.answer','discovery.review',
        'backlog.write','backlog.assess','iteration.manage','evidence.attach','release.prepare','knowledge.propose',
        'membership.manage','agent.assign','architecture.draft']) c
UNION ALL SELECT 'solution_architect', c FROM unnest(ARRAY['project.read','project.comment','discovery.answer','discovery.review',
        'architecture.draft','backlog.write','backlog.assess','evidence.attach','readiness.attest','knowledge.propose',
        'knowledge.approve_technical','agent.assign']) c
UNION ALL SELECT 'engineer', c FROM unnest(ARRAY['project.read','project.comment','backlog.write','backlog.assess','evidence.attach',
        'readiness.attest','release.prepare','knowledge.propose']) c
UNION ALL SELECT 'operator', c FROM unnest(ARRAY['project.read','project.comment','observation.record','evidence.attach',
        'release.execute','production.verify']) c
UNION ALL SELECT 'business_user', c FROM unnest(ARRAY['project.read','project.comment']) c;

-- One capability lent by one person to another, for a period (IAM-02). The grantor must hold it and it
-- must be delegable; PHP checks both when the row is written, and the rule below checks the dates.
CREATE TABLE delegations (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    grantor_member_id   bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    recipient_member_id bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    capability      text NOT NULL REFERENCES project_capabilities(capability),
    module_id       bigint,                               -- NULL = the grantor's whole scope
    limits          text,                                 -- "routine changes only", in the grantor's words
    starts_at       timestamptz NOT NULL DEFAULT now(),
    expires_at      timestamptz,
    revoked_at      timestamptz,
    revoked_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    CHECK (grantor_member_id <> recipient_member_id),
    CHECK (expires_at IS NULL OR expires_at > starts_at)
);
CREATE INDEX delegations_recipient_idx ON delegations (recipient_member_id, project_id) WHERE revoked_at IS NULL;
CREATE INDEX delegations_grantor_idx ON delegations (grantor_member_id, project_id);

-- ---------------------------------------------------------------------------------------------
-- The isolation rule. Every query, view, export and tool asks one of these; an id alone never
-- authorizes (invariant 2). Being a super-admin or holding skilliks_admin opens nothing here.
-- ---------------------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION skilliks_in_organization(p_organization_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT app_is_active_member() AND EXISTS (
        SELECT 1 FROM organization_members om
         WHERE om.organization_id = p_organization_id AND om.member_id = app_current_member_id() AND om.removed_at IS NULL);
$$;

CREATE OR REPLACE FUNCTION skilliks_in_project(p_project_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT app_is_active_member() AND EXISTS (
        SELECT 1 FROM project_memberships pm
          JOIN projects p ON p.id = pm.project_id
          JOIN organization_members om ON om.organization_id = p.organization_id AND om.member_id = pm.member_id AND om.removed_at IS NULL
         WHERE pm.project_id = p_project_id AND pm.member_id = app_current_member_id() AND pm.revoked_at IS NULL);
$$;

-- May the caller do this, on this project, for this module (NULL = project-wide)? By a role, or by a
-- live delegation. A human_only capability is never an agent's.
CREATE OR REPLACE FUNCTION skilliks_can(p_project_id bigint, p_capability text, p_module_id bigint DEFAULT NULL) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT skilliks_in_project(p_project_id)
       AND (app_member_kind() = 'human' OR NOT (SELECT human_only FROM project_capabilities WHERE capability = p_capability))
       AND (EXISTS (SELECT 1 FROM project_memberships pm
                      JOIN project_role_capabilities rc ON rc.project_role = pm.project_role
                     WHERE pm.project_id = p_project_id AND pm.member_id = app_current_member_id() AND pm.revoked_at IS NULL
                       AND rc.capability = p_capability
                       AND (pm.module_id IS NULL OR pm.module_id = p_module_id))
         OR EXISTS (SELECT 1 FROM delegations d
                     WHERE d.project_id = p_project_id AND d.recipient_member_id = app_current_member_id()
                       AND d.capability = p_capability AND d.revoked_at IS NULL
                       AND d.starts_at <= now() AND (d.expires_at IS NULL OR d.expires_at > now())
                       AND (d.module_id IS NULL OR d.module_id = p_module_id)));
$$;

-- A project is writable only where it is authoritative (specification 11).
CREATE OR REPLACE FUNCTION skilliks_project_writable(p_project_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT EXISTS (SELECT 1 FROM projects WHERE id = p_project_id AND authority = 'authoritative' AND phase <> 'archived');
$$;

-- Once a project has a System Owner it never drops to none (IAM-02).
CREATE OR REPLACE FUNCTION project_memberships_keep_owner() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.project_role = 'system_owner' AND OLD.revoked_at IS NULL
       AND (TG_OP = 'DELETE' OR NEW.revoked_at IS NOT NULL OR NEW.project_role <> 'system_owner')
       AND EXISTS (SELECT 1 FROM projects WHERE id = OLD.project_id)
       AND NOT EXISTS (SELECT 1 FROM project_memberships
                        WHERE project_id = OLD.project_id AND project_role = 'system_owner'
                          AND revoked_at IS NULL AND id <> OLD.id) THEN
        RAISE EXCEPTION 'A project keeps at least one active System Owner; transfer ownership first'
              USING ERRCODE = 'check_violation';
    END IF;
    RETURN COALESCE(NEW, OLD);
END$$;
CREATE TRIGGER project_memberships_keep_owner BEFORE UPDATE OR DELETE ON project_memberships
    FOR EACH ROW EXECUTE FUNCTION project_memberships_keep_owner();

GRANT SELECT, INSERT, UPDATE ON customer_organizations, organization_members, projects, project_memberships, delegations TO skilliks_rw;
GRANT SELECT, INSERT ON project_phase_events TO skilliks_rw;
GRANT SELECT ON project_capabilities, project_role_capabilities TO skilliks_rw, skilliks_records_ro;
GRANT EXECUTE ON FUNCTION skilliks_in_organization(bigint), skilliks_in_project(bigint), skilliks_can(bigint, text, bigint),
    skilliks_project_writable(bigint) TO skilliks_rw, skilliks_records_ro, skilliks_activity_ro;

COMMIT;
