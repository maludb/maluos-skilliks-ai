-- 013: iterations (ITR-01 to ITR-04).
--
-- provenance (the owner, decision 17):
--   iterations              reuse of the shape of maludb-os-projects db/007 `sprints`, under the
--                           specification's name (2.2: Iteration is the term; there is no Sprint entity).
--                           Columns, types, checks and the unique constraint are the canonical ones.
--                           The state list is widened with 'cancelled'; the canonical 'future' and
--                           'closed' are shown as Planned and Completed. appended: uuid,
--                           organization_id, lead_member_id, delivery_plan, capacity_notes, review,
--                           retrospective, cancelled_*, lock_version.
--   iteration_scope_events  reuse of the shape of `sprint_scope_events` (db/007 with db/014's
--                           'committed'); sprint_id and issue_id take this application's names. The
--                           event list is widened with 'carried' and 'returned'. appended: project_id,
--                           reason, displaced_item_id, authorized_by, approval_id (ITR-02).
BEGIN;

CREATE TABLE iterations (
    id                bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id        bigint NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    name              text NOT NULL CHECK (length(name) BETWEEN 1 AND 80),
    goal              text,                                         -- the Iteration Goal: one coherent business outcome
    state             text NOT NULL DEFAULT 'future' CHECK (state IN ('future', 'active', 'closed', 'cancelled')),
    start_date        date,
    end_date          date,
    sort_order        integer NOT NULL DEFAULT 0,
    committed_points  numeric(8,1),                                 -- optional here: story points are optional (BLG-03)
    completed_points  numeric(8,1),
    carried_points    numeric(8,1),
    started_by        bigint REFERENCES members(id) ON DELETE SET NULL,
    started_at        timestamptz,
    closed_by         bigint REFERENCES members(id) ON DELETE SET NULL,
    closed_at         timestamptz,
    created_by        bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI)
    uuid              uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id   bigint NOT NULL,
    lead_member_id    bigint REFERENCES members(id) ON DELETE SET NULL,
    delivery_plan     text,
    capacity_notes    text,                                         -- consultant and SME availability
    review            text,                                         -- demonstrated outcomes, acceptance decisions, unfinished work
    retrospective     text,                                         -- what helped, what hindered, one or two actions
    review_is_draft   boolean NOT NULL DEFAULT false,               -- an agent's summary, until a person confirms it (ITR-04)
    cancelled_at      timestamptz,
    cancelled_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    cancelled_reason  text,
    lock_version      integer NOT NULL DEFAULT 1,
    UNIQUE (project_id, name),
    CHECK (start_date IS NULL OR end_date IS NULL OR end_date >= start_date),
    CHECK ((state = 'active') = (started_at IS NOT NULL AND closed_at IS NULL AND cancelled_at IS NULL)),
    CHECK ((state = 'closed') = (closed_at IS NOT NULL)),
    CHECK ((state = 'cancelled') = (cancelled_at IS NOT NULL)),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (id, project_id)
);
-- One active iteration per project (ITR-01, MVP).
CREATE UNIQUE INDEX iterations_one_active ON iterations (project_id) WHERE state = 'active';
CREATE TRIGGER iterations_touch BEFORE UPDATE ON iterations FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

ALTER TABLE backlog_items ADD CONSTRAINT backlog_items_iteration_fk FOREIGN KEY (iteration_id, project_id) REFERENCES iterations (id, project_id);

-- The iteration's selection and everything that happened to it. 'committed' rows are the original
-- selection and are never removed, so closing keeps the history (ITR-03).
CREATE TABLE iteration_scope_events (
    id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    iteration_id bigint NOT NULL REFERENCES iterations(id) ON DELETE CASCADE,
    item_id      bigint NOT NULL,                                   -- no FK: the trace outlives the item
    event        text NOT NULL CHECK (event IN ('committed', 'added', 'removed', 'done', 'reopened', 'estimated', 'carried', 'returned')),
    points       numeric(6,1),
    by_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    occurred_at  timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI)
    project_id   bigint NOT NULL,
    reason       text,                                              -- required for a change after the start (ITR-02)
    displaced_item_id bigint,                                       -- the work an urgent addition displaced
    authorized_by bigint REFERENCES members(id) ON DELETE SET NULL,
    approval_id  bigint REFERENCES approvals(id) ON DELETE SET NULL,
    carried_to_iteration_id bigint REFERENCES iterations(id) ON DELETE SET NULL
);
CREATE INDEX iteration_scope_events_iteration_idx ON iteration_scope_events (iteration_id, occurred_at);
CREATE INDEX iteration_scope_events_item_idx ON iteration_scope_events (item_id);

GRANT SELECT, INSERT, UPDATE ON iterations TO skilliks_rw;
GRANT SELECT, INSERT ON iteration_scope_events TO skilliks_rw;

COMMIT;
