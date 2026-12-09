-- 016: agents and inference policy (AGT-01 to AGT-08).
--
-- The agents themselves live and run in the kernel; the application holds no model key (the house
-- contract; docs/m0-platform-inventory.md, decision D). These tables are the application's own record
-- AROUND a kernel run: what was asked, on which revision, under which policy, what came back, and what
-- a person did with it.
--
-- provenance:
--   agent_dispatches   reuse: gl/db/014_recurring_notifications.sql. The kind list is ours.
--   agent_assignments, data_categories, inference_policies, agent_runs, tool_attempts, agent_proposals   new.
--                      The kernel's agent_runs and prompt_ledger are the kernel's own (never copied,
--                      never read from its database); ours adds queued and blocked, the source
--                      revision and the policy snapshot, which the kernel does not keep.
BEGIN;

-- The Implementation Coordinator (module_id NULL) and the Module Specialist Agents (AGT-01). An
-- assignment may exist before any agent can run: agent_member_id is set once the kernel has hired it.
CREATE TABLE agent_assignments (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    module_id       bigint,
    kind            text NOT NULL CHECK (kind IN ('coordinator', 'module_specialist')),
    agent_name      text NOT NULL,
    agent_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    purpose         text,
    knowledge_sources text,
    tool_scopes     text[] NOT NULL DEFAULT '{}',         -- the tools of the contract (specification 8) it may call
    escalation_member_id bigint REFERENCES members(id) ON DELETE SET NULL,   -- the human it escalates to
    status          text NOT NULL DEFAULT 'planned' CHECK (status IN ('planned', 'active', 'suspended', 'ended')),
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id) ON DELETE CASCADE,
    CHECK ((kind = 'coordinator') = (module_id IS NULL)),
    UNIQUE (id, project_id)
);
CREATE UNIQUE INDEX agent_assignments_one_coordinator ON agent_assignments (project_id) WHERE kind = 'coordinator' AND status <> 'ended';
CREATE TRIGGER agent_assignments_touch BEFORE UPDATE ON agent_assignments FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- The customer's own classes of content. Anything unclassified is treated as restricted for cloud
-- transmission until the owner sets policy (AGT-04).
CREATE TABLE data_categories (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    category_key    text NOT NULL CHECK (category_key ~ '^[a-z][a-z0-9_]{0,39}$'),
    name            text NOT NULL,
    description     text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (project_id, category_key)
);

-- One per project. The policy itself (mode, permitted categories per provider, provider and model
-- allowlist, cost limits, escalation conditions, outage behaviour) is the content of each revision,
-- approved by the System Owner as an inference_boundary. Only the approved revision is enforced.
CREATE TABLE inference_policies (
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
CREATE TRIGGER inference_policies_touch BEFORE UPDATE ON inference_policies FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE agent_runs (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,     -- the task id
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    assignment_id   bigint NOT NULL,
    state           text NOT NULL DEFAULT 'queued' CHECK (state IN ('queued', 'running', 'blocked', 'succeeded', 'failed', 'cancelled')),   -- AGT-05
    task            text NOT NULL,                        -- what was asked, in one line
    correlation_id  text,
    subject_type    text,
    subject_id      bigint,
    source_revision_id bigint,                            -- the revision the run read; a newer one at the end is a conflict, not an overwrite
    input_refs      jsonb NOT NULL DEFAULT '[]'::jsonb,   -- references to what was sent, never the content
    policy_revision_id bigint,                            -- the approved policy the dispatch was checked against
    policy_snapshot jsonb,
    data_categories text[] NOT NULL DEFAULT '{}',         -- the classes of the context
    blocked_reason  text,                                 -- why it was not dispatched: prohibited escalation, restricted data, spend cap
    provider        text,
    model           text,
    kernel_run_id   bigint,                               -- the kernel's run, once dispatched (no FK: another database)
    usage           jsonb,
    reserved_cost   numeric(12,4),                        -- NULL = the kernel cannot reserve (recorded as unmet, AGT-06)
    actual_cost     numeric(12,4),                        -- NULL = unknown, never zero
    currency        text,
    attempts        integer NOT NULL DEFAULT 0,
    error           text,                                 -- sanitized
    error_kind      text CHECK (error_kind IN ('model', 'policy', 'kernel', 'save', 'timeout')),   -- a model failure is not a save failure (AGT-08)
    requested_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    queued_at       timestamptz NOT NULL DEFAULT now(),
    started_at      timestamptz,
    finished_at     timestamptz,
    cancelled_at    timestamptz,
    cancelled_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (assignment_id, project_id) REFERENCES agent_assignments (id, project_id),
    FOREIGN KEY (source_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (policy_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (id, project_id),
    CHECK (state <> 'blocked' OR blocked_reason IS NOT NULL)
);
CREATE INDEX agent_runs_project_idx ON agent_runs (project_id, queued_at DESC);
CREATE INDEX agent_runs_queue_idx ON agent_runs (queued_at) WHERE state = 'queued';
CREATE INDEX agent_runs_kernel_idx ON agent_runs (kernel_run_id);

-- Each call of a tool of the contract by a run: the same application service a person's action uses.
CREATE TABLE tool_attempts (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id      bigint NOT NULL,
    run_id          bigint NOT NULL,
    tool            text NOT NULL,
    idempotency_key text,
    expected_revision_id bigint,
    outcome         text NOT NULL CHECK (outcome IN ('ok', 'refused', 'conflict', 'error')),
    refusal         text,                                 -- why authorization said no (AT-12)
    result_ref      jsonb,
    occurred_at     timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (run_id, project_id) REFERENCES agent_runs (id, project_id) ON DELETE CASCADE
);
CREATE INDEX tool_attempts_run_idx ON tool_attempts (run_id, occurred_at);
CREATE UNIQUE INDEX tool_attempts_idempotency ON tool_attempts (run_id, tool, idempotency_key) WHERE idempotency_key IS NOT NULL;

-- What an agent proposes, held until a person decides (UX-05, AGT-07). Nothing an agent writes changes
-- an approved record, an order or a scope; it lands here, with its base revision, and a person accepts,
-- edits or discards it. A proposal whose base has moved on is a conflict to review.
CREATE TABLE agent_proposals (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    run_id          bigint,
    kind            text NOT NULL CHECK (kind IN ('question', 'answer', 'decision', 'backlog_item', 'item_revision', 'reprioritization',
                                                  'iteration_plan', 'knowledge_update', 'iteration_review', 'estimate')),
    subject_type    text,
    subject_id      bigint,
    base_revision_id bigint,
    payload         jsonb NOT NULL,
    assumptions     text,                                 -- unresolved assumptions, shown with the proposal
    sources         jsonb NOT NULL DEFAULT '[]'::jsonb,
    used_draft_knowledge boolean NOT NULL DEFAULT false,  -- disclosed (KNO-02)
    status          text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'edited', 'discarded', 'conflict', 'withdrawn')),
    decided_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    decided_at      timestamptz,
    result_type     text,                                 -- what accepting it created or changed
    result_id       bigint,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (run_id, project_id) REFERENCES agent_runs (id, project_id) ON DELETE SET NULL (run_id),
    FOREIGN KEY (base_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    CHECK ((status IN ('accepted', 'edited', 'discarded')) = (decided_by IS NOT NULL))
);
CREATE INDEX agent_proposals_pending_idx ON agent_proposals (project_id, created_at DESC) WHERE status = 'pending';
CREATE INDEX agent_proposals_subject_idx ON agent_proposals (subject_type, subject_id);

CREATE TABLE agent_dispatches (
    id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_type      text,
    record_id        bigint,
    agent_member_id  bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    kind             text NOT NULL CHECK (kind IN ('question_drafting', 'decision_drafting', 'item_drafting', 'assessment', 'iteration_summary',
                                                   'knowledge_update', 'evidence_gap', 'ask')),
    via              text NOT NULL CHECK (via IN ('chat', 'wake', 'duty')),
    acting_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    run_id           bigint,
    request_id       text,
    status           text NOT NULL DEFAULT 'sent' CHECK (status IN ('sent', 'answered', 'refused', 'failed', 'awaiting_approval')),
    reply_excerpt    text,                                                 -- at most 200 characters
    detail           text,
    attempts         integer NOT NULL DEFAULT 1,
    created_at       timestamptz NOT NULL DEFAULT now(),
    answered_at      timestamptz
);
CREATE INDEX agent_dispatches_record_idx ON agent_dispatches (record_type, record_id, created_at DESC);
CREATE INDEX agent_dispatches_agent_idx ON agent_dispatches (agent_member_id, created_at DESC);
CREATE INDEX agent_dispatches_acting_idx ON agent_dispatches (acting_member_id);

GRANT SELECT, INSERT, UPDATE ON agent_assignments, inference_policies, agent_runs, agent_proposals, agent_dispatches TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON data_categories TO skilliks_rw;
GRANT SELECT, INSERT ON tool_attempts TO skilliks_rw;

COMMIT;
