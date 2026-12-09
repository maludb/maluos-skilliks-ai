-- 007: proof. Immutable revisions of anything that can be approved, and approvals bound to exactly
-- one revision (APR-01 to APR-04, invariants 3 and 4).
--
-- provenance: all new. Compared with Spaces' page_versions (a page's saved body, restorable) and the
-- ledger's posted entries (immutable by rule): neither binds a human decision to an exact version of
-- arbitrary content, with conditions.
--
-- The model: a versioned subject (charter, blueprint, decision, backlog item, definition of done,
-- knowledge entry, release manifest, installation plan) has a current_revision_id. Changing its
-- versioned content writes a new content_revisions row and moves the pointer. An approval names one
-- revision. Whether an approval still applies is DERIVED: its revision is the subject's current one,
-- and its conditions are complete. There is no approved boolean anywhere.
BEGIN;

CREATE TABLE content_revisions (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    subject_type    text NOT NULL CHECK (subject_type IN ('charter', 'blueprint', 'decision', 'backlog_item', 'definition_of_done',
                                                          'knowledge_entry', 'release_manifest', 'installation_plan', 'inference_policy')),
    subject_id      bigint NOT NULL,
    revision_no     integer NOT NULL CHECK (revision_no >= 1),
    schema_version  integer NOT NULL DEFAULT 1,           -- of the content's shape (NFR-07)
    content         jsonb NOT NULL,                       -- the versioned content only, never record metadata (APR-04)
    digest          text NOT NULL CHECK (digest ~ '^[0-9a-f]{64}$'),   -- sha256 of the canonical JSON
    change_note     text,
    sources         jsonb NOT NULL DEFAULT '[]'::jsonb,   -- what it was drawn from: answers, decisions, an agent run (DIS-04)
    proposed_by_agent_run_id bigint,                      -- set when an agent drafted it (UX-05)
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (subject_type, subject_id, revision_no),
    UNIQUE (id, project_id)
);
CREATE INDEX content_revisions_subject_idx ON content_revisions (subject_type, subject_id, revision_no DESC);

CREATE TABLE approvals (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    approval_type   text NOT NULL CHECK (approval_type IN ('charter', 'decision', 'architecture', 'inference_boundary',
                        'technical_readiness', 'business_acceptance', 'release_authorization', 'definition_of_done',
                        'knowledge_business', 'knowledge_technical', 'installation_plan', 'scope_change', 'backlog_order')),
    subject_type    text NOT NULL,
    subject_id      bigint NOT NULL,
    revision_id     bigint NOT NULL,
    artifact_digest text,                                 -- the candidate or manifest digest, where one exists
    outcome         text NOT NULL CHECK (outcome IN ('approved', 'rejected', 'changes_requested')),
    comment         text,
    capability      text NOT NULL,                        -- the capability the approver acted under, checked at that moment (APR-02)
    delegation_id   bigint REFERENCES delegations(id) ON DELETE SET NULL,
    approver_member_id bigint REFERENCES members(id) ON DELETE SET NULL,   -- NULL only for an imported approval of an unmapped person
    approver_name   text NOT NULL,                        -- as displayed at the time; attribution survives a handoff (XFR-04)
    source_actor_ref text,                                -- the approver's identity on the installation it was made on
    imported        boolean NOT NULL DEFAULT false,       -- history, never a live privilege (APR-02)
    decided_at      timestamptz NOT NULL DEFAULT now(),
    request_id      text,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (revision_id, project_id) REFERENCES content_revisions (id, project_id),
    CHECK (imported OR approver_member_id IS NOT NULL)
);
CREATE INDEX approvals_subject_idx ON approvals (subject_type, subject_id, decided_at DESC);
CREATE INDEX approvals_revision_idx ON approvals (revision_id);
CREATE INDEX approvals_approver_idx ON approvals (approver_member_id, decided_at DESC);

-- A conditional approval satisfies no gate until every condition has evidence and a named human verifier (APR-03).
CREATE TABLE approval_conditions (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    approval_id     bigint NOT NULL REFERENCES approvals(id) ON DELETE CASCADE,
    description     text NOT NULL,
    completed_at    timestamptz,
    evidence        text,
    verified_by     bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    CHECK ((completed_at IS NULL) = (verified_by IS NULL)),
    CHECK (completed_at IS NULL OR evidence IS NOT NULL)
);
CREATE INDEX approval_conditions_approval_idx ON approval_conditions (approval_id);

-- Someone is asked for a decision. It lands in their My Work (UX-01) and is how an agent asks (request_review).
CREATE TABLE review_requests (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    approval_type   text NOT NULL,
    subject_type    text NOT NULL,
    subject_id      bigint NOT NULL,
    revision_id     bigint,                               -- the revision the request is about
    requested_of    bigint REFERENCES members(id) ON DELETE CASCADE,   -- a person, or
    requested_role  text,                                 -- whoever holds this project role
    module_id       bigint,
    why             text NOT NULL,                        -- why it matters, shown beside the action (UX-01)
    due_on          date,
    status          text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'answered', 'withdrawn', 'stale')),
    approval_id     bigint REFERENCES approvals(id) ON DELETE SET NULL,
    requested_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    requested_by_agent_run_id bigint,
    created_at      timestamptz NOT NULL DEFAULT now(),
    closed_at       timestamptz,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (revision_id, project_id) REFERENCES content_revisions (id, project_id),
    CHECK ((requested_of IS NULL) <> (requested_role IS NULL))
);
CREATE INDEX review_requests_person_idx ON review_requests (requested_of) WHERE status = 'open';
CREATE INDEX review_requests_role_idx ON review_requests (project_id, requested_role) WHERE status = 'open';
CREATE INDEX review_requests_subject_idx ON review_requests (subject_type, subject_id);

-- Immutable and append-only, by trigger as well as by grant.
CREATE OR REPLACE FUNCTION skilliks_refuse_change() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% is append-only: % is refused', TG_TABLE_NAME, TG_OP USING ERRCODE = 'restrict_violation';
END$$;
CREATE TRIGGER content_revisions_immutable BEFORE UPDATE ON content_revisions FOR EACH ROW EXECUTE FUNCTION skilliks_refuse_change();
CREATE TRIGGER approvals_immutable BEFORE UPDATE ON approvals FOR EACH ROW EXECUTE FUNCTION skilliks_refuse_change();

-- An agent can never be an approver, whatever called the insert (IAM-04, AT-07, AT-12).
CREATE OR REPLACE FUNCTION approvals_human_only() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.approver_member_id IS NOT NULL
       AND (SELECT member_kind FROM members WHERE id = NEW.approver_member_id) IS DISTINCT FROM 'human' THEN
        RAISE EXCEPTION 'Only a person can approve' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END$$;
CREATE TRIGGER approvals_human_only BEFORE INSERT ON approvals FOR EACH ROW EXECUTE FUNCTION approvals_human_only();

-- Does this approval count now? Its outcome is approved and no condition is open. Whether its revision
-- is still the current one is the subject's question (each subject table has current_revision_id).
CREATE OR REPLACE FUNCTION approval_is_satisfied(p_approval_id bigint) RETURNS boolean
    LANGUAGE sql STABLE AS $$
    SELECT EXISTS (SELECT 1 FROM approvals a WHERE a.id = p_approval_id AND a.outcome = 'approved')
       AND NOT EXISTS (SELECT 1 FROM approval_conditions c WHERE c.approval_id = p_approval_id AND c.completed_at IS NULL);
$$;

-- The decision of one type that stands on one revision: the latest one made. It counts only if it is
-- an approval with no open condition; a later rejection or request for changes displaces an earlier
-- approval. Returns the approval's id, or NULL.
CREATE OR REPLACE FUNCTION revision_approval(p_revision_id bigint, p_approval_type text) RETURNS bigint
    LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN approval_is_satisfied(latest.id) THEN latest.id END
      FROM (SELECT max(a.id) AS id FROM approvals a
             WHERE a.revision_id = p_revision_id AND a.approval_type = p_approval_type) latest;
$$;

GRANT SELECT, INSERT ON content_revisions, approvals TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE ON approval_conditions, review_requests TO skilliks_rw;
GRANT EXECUTE ON FUNCTION approval_is_satisfied(bigint), revision_approval(bigint, text) TO skilliks_rw, skilliks_records_ro;

COMMIT;
