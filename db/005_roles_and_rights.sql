-- 005: the kernel roles and the rights they give (roles-and-rights.md).
--
-- provenance: reuse of the roles catalogue shape (maludb-os-projects db/005), tables named skilliks_*.
--
-- These roles say who may use the application AT ALL. They are published to the kernel by the records
-- MCP server's app_roles tool and granted there by the super-admin. What a person may do inside one
-- project is NOT here: that is a project membership (db/006), the application's own data, as
-- project_team is in Projects. Platform administration confers no business approval (IAM-03): no
-- right below lets its holder read a project's content or approve anything.
BEGIN;

CREATE TABLE skilliks_rights (
    right_key   text PRIMARY KEY CHECK (right_key ~ '^[a-z][a-z0-9_.]{0,59}$'),
    description text NOT NULL,
    sort_order  integer NOT NULL DEFAULT 0
);
CREATE TABLE skilliks_roles (
    role_key    text PRIMARY KEY CHECK (role_key ~ '^[a-z][a-z0-9_]{0,39}$'),
    name        text NOT NULL,
    description text NOT NULL,
    capability  text NOT NULL CHECK (capability IN ('read', 'write', 'admin')),
    is_admin    boolean NOT NULL DEFAULT false,
    sort_order  integer NOT NULL DEFAULT 0,
    CHECK (NOT is_admin OR capability = 'admin')
);
CREATE UNIQUE INDEX skilliks_roles_one_admin ON skilliks_roles (is_admin) WHERE is_admin;
CREATE TABLE skilliks_role_rights (
    role_key  text NOT NULL REFERENCES skilliks_roles(role_key) ON DELETE CASCADE,
    right_key text NOT NULL REFERENCES skilliks_rights(right_key) ON DELETE CASCADE,
    PRIMARY KEY (role_key, right_key)
);

INSERT INTO skilliks_rights (right_key, description, sort_order) VALUES
 ('work.participate',    'Open the application and work in the organizations and projects they are a member of', 1),
 ('project.create',      'Create a project in an organization they are assigned to', 2),
 ('catalog.write',       'Maintain consultant-kept catalog entries for applications', 3),
 ('organization.enrol',  'Enrol a customer organization and assign its first consultant', 4),
 ('transfer.operate',    'Pair installations and operate a project handoff', 5),
 ('installation.admin',  'See installation health, queues and failed tasks; change the installation''s settings', 6);

INSERT INTO skilliks_roles (role_key, name, description, capability, is_admin, sort_order) VALUES
 ('participant',    'Participant',    'Works in the projects they are a member of. Every customer person and consultant holds it.', 'write', false, 1),
 ('consultant',     'Consultant',     'Also creates projects in the organizations they are assigned to and maintains catalog entries.', 'write', false, 2),
 ('skilliks_admin', 'Administrator',  'Enrols organizations, operates handoffs and looks after the installation. Sees no project without a membership and approves nothing by this role. A super-admin holds this role.', 'admin', true, 3);

INSERT INTO skilliks_role_rights (role_key, right_key)
SELECT 'participant', r FROM unnest(ARRAY['work.participate']) r
UNION ALL SELECT 'consultant', r FROM unnest(ARRAY['work.participate','project.create','catalog.write']) r
UNION ALL SELECT 'skilliks_admin', right_key FROM skilliks_rights;

-- Each member's roles, as the kernel sends them.
ALTER TABLE members ADD COLUMN roles text[] NOT NULL DEFAULT '{}';
COMMENT ON COLUMN members.roles IS 'The roles the kernel says this member holds (claims.roles / feed access[].roles). Written only from the kernel''s word, like capability.';

-- The rule: a right the member's roles give, or, roles not yet sent, the role the capability implies.
CREATE OR REPLACE FUNCTION skilliks_has_right(p_right text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT app_is_super_admin()
        OR EXISTS (SELECT 1 FROM members m
                     JOIN skilliks_role_rights rr ON rr.role_key = ANY (m.roles)
                    WHERE m.id = app_current_member_id() AND m.status = 'active' AND m.capability IS NOT NULL
                      AND rr.right_key = p_right)
        OR EXISTS (SELECT 1 FROM members m
                     JOIN skilliks_role_rights rr ON rr.role_key = CASE m.capability WHEN 'admin' THEN 'skilliks_admin' ELSE 'participant' END
                    WHERE m.id = app_current_member_id() AND m.status = 'active' AND m.capability IS NOT NULL
                      AND cardinality(m.roles) = 0 AND rr.right_key = p_right);
$$;

CREATE OR REPLACE FUNCTION skilliks_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
    SELECT app_is_super_admin() OR (app_member_kind() = 'human' AND skilliks_has_right('installation.admin'));
$$;

-- What app_roles answers, in one read.
CREATE OR REPLACE VIEW mcp_app_roles AS
SELECT r.role_key, r.name, r.description, r.capability, r.is_admin, r.sort_order,
       COALESCE((SELECT array_agg(rr.right_key ORDER BY h.sort_order) FROM skilliks_role_rights rr
                   JOIN skilliks_rights h ON h.right_key = rr.right_key WHERE rr.role_key = r.role_key), '{}') AS rights
FROM skilliks_roles r;

GRANT SELECT ON skilliks_rights, skilliks_roles, skilliks_role_rights, mcp_app_roles TO skilliks_rw, skilliks_records_ro;
GRANT EXECUTE ON FUNCTION skilliks_has_right(text), skilliks_is_admin() TO skilliks_rw, skilliks_records_ro, skilliks_activity_ro;

COMMIT;
