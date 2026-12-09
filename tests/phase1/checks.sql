-- Phase 1 checks: the rules the schema itself enforces. Run by tests/phase1/run.sh on a scratch
-- database after db/*.sql. Each block raises on failure; "ok N" lines are the passes.
\set ON_ERROR_STOP 1
\set QUIET 1

CREATE OR REPLACE FUNCTION pg_temp.act_as(p bigint) RETURNS void LANGUAGE sql AS
$$ SELECT set_config('app.member_id', p::text, false) $$;

CREATE OR REPLACE FUNCTION pg_temp.refused(p_sql text) RETURNS boolean LANGUAGE plpgsql AS $$
BEGIN
    EXECUTE p_sql;
    RETURN false;
EXCEPTION WHEN others THEN
    RETURN true;
END$$;

-- Two customers, A and B. Alice owns A's project; Carl is a consultant on A; Bob belongs to B only;
-- Ada is the installation's super-admin with no membership anywhere; Pat is an agent on A's project.
INSERT INTO members (id, member_kind, display_name, business_role, status, capability, roles) VALUES
 (1, 'human', 'Alice Owner',   'user',        'active', 'write', '{participant}'),
 (2, 'human', 'Carl Consult',  'user',        'active', 'write', '{participant,consultant}'),
 (3, 'human', 'Bob Other',     'user',        'active', 'write', '{participant}'),
 (4, 'human', 'Ada Admin',     'super_admin', 'active', 'admin', '{skilliks_admin}'),
 (5, 'agent', 'Pat Purchasing','user',        'active', 'write', '{participant}'),
 (6, 'human', 'Sam Sme',       'user',        'active', 'write', '{participant}');
INSERT INTO methodology_versions (version, name, document, digest) VALUES (2, 'test', '{}', 'x');
INSERT INTO customer_organizations (name, slug) VALUES ('Acme', 'acme'), ('Bolt', 'bolt');
INSERT INTO organization_members (organization_id, member_id, kind) VALUES (1,1,'customer'), (1,2,'consultant'), (1,5,'consultant'), (1,6,'customer'), (2,3,'customer');
INSERT INTO projects (organization_id, project_key, name, methodology_version) VALUES (1, 'ACME', 'Acme implementation', 2), (2, 'BOLT', 'Bolt implementation', 2);
INSERT INTO project_memberships (organization_id, project_id, member_id, project_role) VALUES
 (1,1,1,'system_owner'), (1,1,2,'implementation_lead'), (1,1,5,'engineer'), (1,1,6,'sme'), (2,2,3,'system_owner');

-- 1. Isolation (IAM-01, invariant 2, AT-01): membership opens a project, nothing else does.
DO $$
BEGIN
    PERFORM pg_temp.act_as(1);
    ASSERT skilliks_in_project(1), 'the owner sees her project';
    ASSERT NOT skilliks_in_project(2), 'and not the other customer''s';
    ASSERT NOT skilliks_in_organization(2);
    PERFORM pg_temp.act_as(3);
    ASSERT NOT skilliks_in_project(1), 'a guessed id opens nothing';
    PERFORM pg_temp.act_as(4);
    ASSERT skilliks_has_right('organization.enrol'), 'the admin may enrol';
    ASSERT NOT skilliks_in_project(1) AND NOT skilliks_in_project(2), 'the super-admin sees no project without a membership (IAM-03)';
    ASSERT NOT skilliks_can(1, 'release.authorize'), 'and approves nothing';
    PERFORM set_config('app.member_id', '', false);
    ASSERT NOT skilliks_in_project(1), 'nobody is nobody';
    RAISE NOTICE 'ok 1 isolation';
END$$;

-- 2. Capabilities by role, by module, by delegation, and never an agent's (IAM-02, IAM-04).
INSERT INTO project_modules (organization_id, project_id, module_key, name) VALUES (1,1,'purchasing','Purchasing'), (1,1,'inventory','Inventory');
INSERT INTO project_memberships (organization_id, project_id, member_id, project_role, module_id) VALUES (1,1,6,'process_owner',1);
DO $$
BEGIN
    PERFORM pg_temp.act_as(1);
    ASSERT skilliks_can(1, 'release.authorize');
    ASSERT NOT skilliks_can(1, 'readiness.attest'), 'the owner is not the engineer';
    PERFORM pg_temp.act_as(6);
    ASSERT skilliks_can(1, 'business.accept', 1), 'process owner of Purchasing accepts Purchasing';
    ASSERT NOT skilliks_can(1, 'business.accept', 2), 'and not Inventory';
    ASSERT NOT skilliks_can(1, 'business.accept'), 'and not project-wide';
    PERFORM pg_temp.act_as(2);
    ASSERT NOT skilliks_can(1, 'release.authorize'), 'the consultant cannot authorize a release by being a consultant';
    INSERT INTO delegations (organization_id, project_id, grantor_member_id, recipient_member_id, capability, expires_at)
    VALUES (1, 1, 1, 2, 'release.authorize', now() + interval '1 day');
    ASSERT skilliks_can(1, 'release.authorize'), 'a live delegation gives it';
    UPDATE delegations SET revoked_at = now() WHERE recipient_member_id = 2;
    ASSERT NOT skilliks_can(1, 'release.authorize'), 'revocation removes it';
    INSERT INTO delegations (organization_id, project_id, grantor_member_id, recipient_member_id, capability, starts_at, expires_at)
    VALUES (1, 1, 1, 2, 'release.authorize', now() - interval '2 days', now() - interval '1 day');
    ASSERT NOT skilliks_can(1, 'release.authorize'), 'an expired delegation gives nothing';
    PERFORM pg_temp.act_as(5);
    ASSERT skilliks_can(1, 'evidence.attach'), 'the agent may attach evidence';
    ASSERT NOT skilliks_can(1, 'readiness.attest'), 'but a human_only capability is never an agent''s, whatever its role';
    INSERT INTO delegations (organization_id, project_id, grantor_member_id, recipient_member_id, capability) VALUES (1, 1, 1, 5, 'business.accept');
    ASSERT NOT skilliks_can(1, 'business.accept'), 'nor by delegation';
    RAISE NOTICE 'ok 2 capabilities';
END$$;

-- 3. Approvals: bound to a revision, append-only, human only, conditions gate (APR-01 to APR-04).
INSERT INTO definition_of_done (organization_id, project_id) VALUES (1,1);
INSERT INTO content_revisions (organization_id, project_id, subject_type, subject_id, revision_no, content, digest, created_by)
VALUES (1,1,'definition_of_done',1,1,'{"checks":["a"]}', repeat('a',64), 2),
       (1,1,'definition_of_done',1,2,'{"checks":["a","b"]}', repeat('b',64), 2);
DO $$
DECLARE a1 bigint; a2 bigint;
BEGIN
    INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_member_id, approver_name)
    VALUES (1,1,'definition_of_done','definition_of_done',1,1,'approved','dod.approve',1,'Alice Owner') RETURNING id INTO a1;
    ASSERT revision_approval(1, 'definition_of_done') = a1, 'revision 1 is approved';
    ASSERT revision_approval(2, 'definition_of_done') IS NULL, 'revision 2 is not: approval does not survive a change (APR-04)';
    ASSERT pg_temp.refused('UPDATE approvals SET outcome = ''rejected'' WHERE id = ' || a1), 'an approval cannot be edited';
    ASSERT pg_temp.refused('UPDATE content_revisions SET content = ''{}'' WHERE id = 1'), 'a revision cannot be edited';
    ASSERT pg_temp.refused($q$INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_member_id, approver_name)
                              VALUES (1,1,'definition_of_done','definition_of_done',1,2,'approved','dod.approve',5,'Pat Purchasing')$q$), 'an agent cannot be an approver (AT-07)';
    ASSERT pg_temp.refused($q$INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_name)
                              VALUES (1,1,'definition_of_done','definition_of_done',1,2,'approved','dod.approve','Nobody')$q$), 'a live approval names its approver';
    ASSERT pg_temp.refused($q$INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_member_id, approver_name)
                              VALUES (2,2,'definition_of_done','definition_of_done',1,2,'approved','dod.approve',3,'Bob Other')$q$), 'an approval cannot name another project''s revision (invariant 1)';
    -- a conditional approval satisfies nothing until its condition is verified
    INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_member_id, approver_name)
    VALUES (1,1,'definition_of_done','definition_of_done',1,2,'approved','dod.approve',1,'Alice Owner') RETURNING id INTO a2;
    INSERT INTO approval_conditions (approval_id, description) VALUES (a2, 'Add the access test wording');
    ASSERT revision_approval(2, 'definition_of_done') IS NULL, 'an open condition blocks (APR-03)';
    ASSERT pg_temp.refused('UPDATE approval_conditions SET completed_at = now() WHERE approval_id = ' || a2), 'completion needs evidence and a verifier';
    UPDATE approval_conditions SET completed_at = now(), evidence = 'wording added in revision 2', verified_by = 2 WHERE approval_id = a2;
    ASSERT revision_approval(2, 'definition_of_done') = a2, 'verified: now it counts';
    -- a later rejection of the same revision displaces the approval
    INSERT INTO approvals (organization_id, project_id, approval_type, subject_type, subject_id, revision_id, outcome, capability, approver_member_id, approver_name)
    VALUES (1,1,'definition_of_done','definition_of_done',1,2,'changes_requested','dod.approve',1,'Alice Owner');
    ASSERT revision_approval(2, 'definition_of_done') IS NULL, 'the latest decision stands';
    RAISE NOTICE 'ok 3 approvals';
END$$;

-- 4. A project keeps a System Owner (IAM-02).
DO $$
BEGIN
    ASSERT pg_temp.refused('UPDATE project_memberships SET revoked_at = now() WHERE project_id = 1 AND project_role = ''system_owner'''), 'the last owner cannot be revoked';
    INSERT INTO project_memberships (organization_id, project_id, member_id, project_role) VALUES (1,1,6,'system_owner');
    UPDATE project_memberships SET revoked_at = now() WHERE project_id = 1 AND member_id = 1 AND project_role = 'system_owner';
    ASSERT (SELECT count(*) FROM project_memberships WHERE project_id = 1 AND project_role = 'system_owner' AND revoked_at IS NULL) = 1, 'ownership transferred';
    RAISE NOTICE 'ok 4 system owner';
END$$;

-- 5. Backlog: capture needs only a description and a requester; no dependency cycles; a duplicate names its survivor (BLG-01, BLG-04).
DO $$
BEGIN
    INSERT INTO backlog_items (organization_id, project_id, item_number, title, description, requester_member_id)
    VALUES (1,1,1,'Owner approval above 10,000','Orders above $10,000 require owner approval.',6),
           (1,1,2,'Reminder notifications','Remind the approver.',6),
           (1,1,3,'Third','x',6);
    ASSERT (SELECT status FROM backlog_items WHERE id = 1) = 'proposed';
    ASSERT pg_temp.refused($q$INSERT INTO backlog_items (organization_id, project_id, item_number, title, description) VALUES (1,1,9,'No requester','x')$q$), 'a requester is required';
    INSERT INTO item_links (project_id, from_item_id, to_item_id, kind) VALUES (1,1,2,'blocks'), (1,2,3,'blocks');
    ASSERT pg_temp.refused($q$INSERT INTO item_links (project_id, from_item_id, to_item_id, kind) VALUES (1,3,1,'blocks')$q$), 'a cycle is refused';
    ASSERT pg_temp.refused($q$INSERT INTO item_links (project_id, from_item_id, to_item_id, kind) VALUES (1,1,1,'blocks')$q$), 'a self-dependency is refused';
    ASSERT pg_temp.refused($q$UPDATE backlog_items SET disposition = 'duplicate' WHERE id = 3$q$), 'a duplicate names its canonical item';
    UPDATE backlog_items SET disposition = 'duplicate', canonical_item_id = 2 WHERE id = 3;
    ASSERT pg_temp.refused($q$UPDATE backlog_items SET status = 'done' WHERE id = 1$q$), 'done is not a status: ready for release is';
    RAISE NOTICE 'ok 5 backlog';
END$$;

-- 6. Iterations: one active per project; closing needs no item to be done (ITR-01, ITR-03).
DO $$
BEGIN
    INSERT INTO iterations (organization_id, project_id, name, state, started_at) VALUES (1,1,'Iteration 1','active',now());
    ASSERT pg_temp.refused($q$INSERT INTO iterations (organization_id, project_id, name, state, started_at) VALUES (1,1,'Iteration 2','active',now())$q$), 'one active iteration';
    INSERT INTO iterations (organization_id, project_id, name) VALUES (1,1,'Iteration 2');
    UPDATE iterations SET state = 'closed', closed_at = now() WHERE name = 'Iteration 1';
    UPDATE iterations SET state = 'cancelled', cancelled_at = now(), cancelled_reason = 'replanned' WHERE name = 'Iteration 2';
    RAISE NOTICE 'ok 6 iterations';
END$$;

-- 7. Evidence: a business test is a named person's; an automated pass is not one (VAL-01, invariant 5).
INSERT INTO content_revisions (organization_id, project_id, subject_type, subject_id, revision_no, content, digest) VALUES (1,1,'backlog_item',1,1,'{}', repeat('c',64));
INSERT INTO item_candidates (organization_id, project_id, item_id, candidate_no, item_revision_id, version_ref) VALUES (1,1,1,1,(SELECT max(id) FROM content_revisions),'abc123');
INSERT INTO acceptance_criteria (organization_id, project_id, item_id, criterion_no, statement) VALUES (1,1,1,1,'An order of 10,000.01 waits for the owner');
DO $$
BEGIN
    INSERT INTO test_runs (organization_id, project_id, item_id, candidate_id, criterion_id, test_type, kind, executor_source, started_at, outcome)
    VALUES (1,1,1,1,1,'workflow','automated','ci',now(),'pass');
    ASSERT pg_temp.refused($q$INSERT INTO test_runs (organization_id, project_id, item_id, candidate_id, criterion_id, test_type, kind, executor_source, started_at, outcome)
                              VALUES (1,1,1,1,1,'business','automated','ci',now(),'pass')$q$), 'an automated run is never a business test';
    ASSERT pg_temp.refused($q$INSERT INTO test_runs (organization_id, project_id, item_id, candidate_id, criterion_id, test_type, kind, started_at, outcome)
                              VALUES (1,1,1,1,1,'business','human',now(),'pass')$q$), 'a business test names its tester';
    INSERT INTO test_runs (organization_id, project_id, item_id, candidate_id, criterion_id, test_type, kind, executor_member_id, started_at, outcome)
    VALUES (1,1,1,1,1,'business','human',6,now(),'pass');
    RAISE NOTICE 'ok 7 evidence';
END$$;

-- 8. The writer's grants: the application role cannot rewrite history.
DO $$
BEGIN
    ASSERT NOT has_table_privilege('skilliks_rw', 'approvals', 'UPDATE') AND NOT has_table_privilege('skilliks_rw', 'approvals', 'DELETE');
    ASSERT NOT has_table_privilege('skilliks_rw', 'content_revisions', 'UPDATE') AND NOT has_table_privilege('skilliks_rw', 'content_revisions', 'DELETE');
    ASSERT NOT has_table_privilege('skilliks_rw', 'activity_log', 'UPDATE') AND NOT has_table_privilege('skilliks_rw', 'activity_log', 'DELETE');
    ASSERT NOT has_table_privilege('skilliks_rw', 'item_status_events', 'UPDATE');
    ASSERT NOT has_table_privilege('skilliks_rw', 'transfer_events', 'UPDATE');
    ASSERT NOT has_table_privilege('skilliks_records_ro', 'backlog_items', 'SELECT'), 'the read roles see tables only through mcp_* views';
    ASSERT NOT has_table_privilege('skilliks_activity_ro', 'activity_log', 'SELECT');
    RAISE NOTICE 'ok 8 grants';
END$$;

-- 9. Every project-owned table carries the tenant boundary and a portable id where it is exported.
DO $$
DECLARE missing text;
BEGIN
    SELECT string_agg(t.table_name, ', ') INTO missing
      FROM information_schema.tables t
     WHERE t.table_schema = 'public' AND t.table_type = 'BASE TABLE'
       AND EXISTS (SELECT 1 FROM information_schema.columns c WHERE c.table_name = t.table_name AND c.column_name = 'organization_id')
       AND EXISTS (SELECT 1 FROM information_schema.columns c WHERE c.table_name = t.table_name AND c.column_name = 'project_id')
       AND t.table_name NOT IN ('activity_log', 'notifications', 'outbox_events', 'transfers')
       AND NOT EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid = k.conrelid
                        WHERE r.relname = t.table_name AND k.contype = 'f' AND k.confrelid = 'projects'::regclass
                          AND array_length(k.conkey, 1) = 2);
    ASSERT missing IS NULL, 'no composite project/organization key on: ' || missing;
    RAISE NOTICE 'ok 9 tenant keys';
END$$;
