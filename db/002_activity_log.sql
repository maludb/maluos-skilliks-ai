-- 002: activity memory, the one funnel (memory.md section 2). It exists before the first feature
-- ships; it cannot be backfilled. Every row is shipped to the tenant's one MaluDB as an `activity`
-- episode by mcp/activity_ingest.py (payload key "application": "skilliks" first).
--
-- provenance: reuse, the kernel contract (memory.md) as maludb-os-projects db/002 has it.
-- appended: organization_id, project_id, entity_uuid, correlation_id and two indexes.
BEGIN;

CREATE TABLE activity_log (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    occurred_at     timestamptz NOT NULL DEFAULT now(),
    actor_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    source          text NOT NULL DEFAULT 'web'
                    CHECK (source IN ('web', 'assistant', 'mcp', 'cron', 'agent', 'desk', 'webhook', 'portal', 'api', 'application')),
    action          text NOT NULL,                 -- entity.verb
    screen          text,
    route           text,                          -- "METHOD /path"
    entity_type     text,
    entity_id       bigint,
    before          jsonb,
    after           jsonb,                         -- changed fields only; never an amount for pay
    request_id      text,
    session_id      text,
    ip_address      inet,
    agent_run_id    bigint,                        -- the kernel's run id when an agent acted (no FK)
    department_id   bigint,
    kernel_request_id text,                        -- the kernel's request id for a directory write
    created_at      timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI): the tenant boundary, so activity questions obey the same isolation as
    -- records (specification invariant 2, AT-01), and the record's portable id (XFR-01)
    organization_id bigint,
    project_id      bigint,
    entity_uuid     uuid,
    correlation_id  text                           -- one business action across requests, jobs and agent runs (API-03)
);
CREATE INDEX activity_log_actor_idx   ON activity_log (actor_member_id, occurred_at DESC);
CREATE INDEX activity_log_entity_idx  ON activity_log (entity_type, entity_id, occurred_at DESC);
CREATE INDEX activity_log_action_idx  ON activity_log (action, occurred_at DESC);
CREATE INDEX activity_log_time_idx    ON activity_log (occurred_at DESC);
CREATE INDEX activity_log_request_idx ON activity_log (request_id);
CREATE INDEX activity_log_project_idx ON activity_log (project_id, occurred_at DESC);
CREATE INDEX activity_log_org_idx     ON activity_log (organization_id, occurred_at DESC);

GRANT INSERT, SELECT ON activity_log TO skilliks_rw;
REVOKE ALL ON activity_log FROM skilliks_records_ro, skilliks_activity_ro;

-- The ingest checkpoint: only ever moves forward.
CREATE TABLE activity_ingest_state (
    id          smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    last_id     bigint NOT NULL DEFAULT 0,
    updated_at  timestamptz NOT NULL DEFAULT now()
);
INSERT INTO activity_ingest_state (id, last_id) VALUES (1, 0) ON CONFLICT DO NOTHING;
GRANT SELECT, UPDATE ON activity_ingest_state TO skilliks_rw;

COMMIT;
