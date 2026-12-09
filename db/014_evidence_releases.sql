-- 014: evidence (VAL-01) and releases (REL-01 to REL-04).
--
-- provenance: all new. No sibling keeps test evidence against a candidate version or a release with an
-- authorized manifest. Projects' worklogs and Help Desk's time entries are time; the ledger's posted
-- documents are immutable but are not deployments.
BEGIN;

-- A candidate: one exact version of the work on an item, the thing that is tested, accepted and
-- released. The code stays in its repository; this holds the reference and digest (invariant 6).
CREATE TABLE item_candidates (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    item_id         bigint NOT NULL,
    candidate_no    integer NOT NULL,
    item_revision_id bigint NOT NULL,                     -- the item content it was built for
    repository      text,
    version_ref     text NOT NULL,                        -- a commit, a tag, a configuration export id
    artifact_digest text,
    summary         text,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (item_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (item_id, candidate_no),
    UNIQUE (id, project_id)
);
ALTER TABLE backlog_items ADD CONSTRAINT backlog_items_candidate_fk FOREIGN KEY (current_candidate_id, project_id) REFERENCES item_candidates (id, project_id);
ALTER TABLE done_checks ADD CONSTRAINT done_checks_candidate_fk FOREIGN KEY (candidate_id, project_id) REFERENCES item_candidates (id, project_id);

-- An actual result, never an intention (methodology 7). An automated pass is not business acceptance
-- (invariant 5): kind says which it is, and only a person records a business test.
CREATE TABLE test_runs (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    item_id         bigint NOT NULL,
    candidate_id    bigint NOT NULL,
    criterion_id    bigint,                               -- the acceptance criterion, or
    check_key       text,                                 -- a named check that is not a criterion
    test_type       text NOT NULL CHECK (test_type IN ('technical', 'workflow', 'integration', 'access', 'business')),
    kind            text NOT NULL CHECK (kind IN ('automated', 'human')),
    environment_id  bigint,
    executor_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    executor_agent_run_id bigint,
    executor_source text,                                 -- the CI job or callback that reported it
    started_at      timestamptz NOT NULL,
    ended_at        timestamptz,
    outcome         text NOT NULL CHECK (outcome IN ('pass', 'fail', 'blocked', 'not_run')),
    summary         text,
    log_ref         text,                                 -- a link or path to the log; attachments carry the files
    idempotency_key text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (candidate_id, project_id) REFERENCES item_candidates (id, project_id),
    FOREIGN KEY (criterion_id, project_id) REFERENCES acceptance_criteria (id, project_id),
    FOREIGN KEY (environment_id, project_id) REFERENCES environments (id, project_id),
    CHECK ((criterion_id IS NULL) <> (check_key IS NULL)),
    CHECK (test_type <> 'business' OR (kind = 'human' AND executor_member_id IS NOT NULL)),
    CHECK (kind <> 'human' OR executor_member_id IS NOT NULL),
    UNIQUE (id, project_id)
);
CREATE INDEX test_runs_item_idx ON test_runs (item_id, candidate_id);
CREATE INDEX test_runs_criterion_idx ON test_runs (criterion_id, started_at DESC);
CREATE UNIQUE INDEX test_runs_idempotency ON test_runs (project_id, idempotency_key) WHERE idempotency_key IS NOT NULL;

CREATE TABLE releases (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    release_number  integer NOT NULL,
    name            text NOT NULL,
    environment_id  bigint NOT NULL,
    state           text NOT NULL DEFAULT 'draft'
                    CHECK (state IN ('draft', 'awaiting_authorization', 'authorized', 'deploying', 'deployed_pending_verification',
                                     'verified', 'failed', 'rolled_back', 'cancelled')),   -- REL-02
    window_start    timestamptz,
    window_end      timestamptz,
    operator_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    deployment_steps text,
    data_changes    text,
    communication   text,
    recovery_plan   text,
    follow_up       text,
    manifest_revision_id   bigint,                        -- the immutable manifest under review or authorized
    authorization_approval_id bigint REFERENCES approvals(id) ON DELETE SET NULL,   -- binds to manifest_revision_id
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (environment_id, project_id) REFERENCES environments (id, project_id),
    FOREIGN KEY (manifest_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (project_id, release_number),
    UNIQUE (id, project_id),
    CHECK (window_end IS NULL OR window_start IS NULL OR window_end > window_start)
);
CREATE TRIGGER releases_touch BEFORE UPDATE ON releases FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
ALTER TABLE backlog_items ADD CONSTRAINT backlog_items_release_fk FOREIGN KEY (released_in_release_id, project_id) REFERENCES releases (id, project_id);

-- The working contents while a release is a draft. Requesting authorization freezes them into the
-- manifest revision; changing them afterwards writes a new manifest and resets authorization (REL-02).
CREATE TABLE release_items (
    release_id    bigint NOT NULL,
    item_id       bigint NOT NULL,
    project_id    bigint NOT NULL,
    item_revision_id bigint NOT NULL,
    candidate_id  bigint NOT NULL,
    added_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    added_at      timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (release_id, item_id),
    FOREIGN KEY (release_id, project_id) REFERENCES releases (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id),
    FOREIGN KEY (item_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (candidate_id, project_id) REFERENCES item_candidates (id, project_id)
);

-- Each try at deploying one authorized manifest. A failed or rolled-back attempt stays; a retry is a
-- new row (REL-02, REL-04).
CREATE TABLE release_attempts (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    release_id      bigint NOT NULL,
    attempt_no      integer NOT NULL,
    manifest_revision_id bigint NOT NULL,
    authorization_approval_id bigint NOT NULL REFERENCES approvals(id),
    started_at      timestamptz NOT NULL DEFAULT now(),
    ended_at        timestamptz,
    outcome         text CHECK (outcome IN ('deployed', 'failed', 'rolled_back', 'cancelled')),   -- NULL while deploying
    method          text NOT NULL CHECK (method IN ('manual', 'callback')),   -- a manual claim is labelled manual (REL-03)
    executed_by     bigint REFERENCES members(id) ON DELETE SET NULL,
    source          text,                                 -- the system that reported, for a callback
    deviations      text,
    detail          text,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (release_id, project_id) REFERENCES releases (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (manifest_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (release_id, attempt_no),
    UNIQUE (id, project_id)
);
CREATE UNIQUE INDEX release_attempts_one_open ON release_attempts (release_id) WHERE outcome IS NULL;

-- Production verification: the SME's business check and the operator's technical check, each its own
-- row, by a named person (methodology 5.6). Deployment never implies it (invariant 5).
CREATE TABLE release_verifications (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    project_id      bigint NOT NULL,
    attempt_id      bigint NOT NULL,
    item_id         bigint,                               -- NULL = the release as a whole
    kind            text NOT NULL CHECK (kind IN ('business', 'technical')),
    outcome         text NOT NULL CHECK (outcome IN ('pass', 'fail')),
    method          text NOT NULL CHECK (method IN ('manual', 'automated')),
    notes           text,
    follow_up_item_id bigint,                             -- the defect a failure created or linked
    verified_by     bigint NOT NULL REFERENCES members(id) ON DELETE RESTRICT,
    verified_at     timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (attempt_id, project_id) REFERENCES release_attempts (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id),
    FOREIGN KEY (follow_up_item_id, project_id) REFERENCES backlog_items (id, project_id)
);
CREATE INDEX release_verifications_attempt_idx ON release_verifications (attempt_id);

-- A bearer for an outside system to report test results or a deployment outcome for ONE project, and
-- nothing else (REL-03 "authenticated execution callbacks"). Only the hash is stored.
CREATE TABLE execution_tokens (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    label           text NOT NULL,
    token_hash      text NOT NULL UNIQUE,
    purpose         text NOT NULL CHECK (purpose IN ('test_results', 'deployment')),
    release_id      bigint,
    last_used_at    timestamptz,
    expires_at      timestamptz NOT NULL,
    revoked_at      timestamptz,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (release_id, project_id) REFERENCES releases (id, project_id) ON DELETE CASCADE
);

GRANT SELECT, INSERT ON item_candidates, test_runs, release_verifications TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE ON releases, release_attempts, execution_tokens TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON release_items TO skilliks_rw;

COMMIT;
