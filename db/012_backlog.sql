-- 012: the Product Backlog (BLG-01 to BLG-05) and the Definition of Done (VAL-02).
--
-- provenance:
--   backlog_items   new (the owner, decision 17). Compared with Projects' issues: an issue has a
--                   configurable workflow, story points and a board; a backlog item here has a fixed
--                   state machine with evidence guards, stable acceptance criteria, a candidate
--                   version and three separate approvals. A person who knows `issues` would not
--                   recognise it.
--   acceptance_criteria   new. Compared with Projects' checklist_items (a tick list on an issue):
--                   a criterion has a stable id that test evidence and approvals refer to.
--   item_links      new. Compared with Projects' issue_links: same idea; ours carries the kinds the
--                   specification names (blocks, duplicates, split_from, follows) and refuses cycles.
--   item_flags, item_estimates, item_modules, item_status_events, definition_of_done, done_checks   new.
BEGIN;

CREATE TABLE backlog_items (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    item_number     integer NOT NULL,                     -- with the project key: PUR-14 (BLG-01)
    title           text NOT NULL CHECK (length(title) BETWEEN 1 AND 200),
    description     text NOT NULL,                        -- as captured: all that capture requires, with the requester
    requester_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    requester_person_id bigint,
    item_type       text CHECK (item_type IN ('gap', 'configuration', 'integration', 'defect', 'improvement')),
    status          text NOT NULL DEFAULT 'proposed'
                    CHECK (status IN ('proposed', 'assessed', 'ready', 'in_progress', 'business_review', 'ready_for_release', 'released_verified')),
    disposition     text CHECK (disposition IN ('rejected', 'duplicate')),   -- kept, out of the delivery views (BLG-04)
    disposition_reason text,
    canonical_item_id bigint,                             -- a duplicate's surviving item
    -- progressively captured (BLG-02); the versioned ones are also snapshotted in content_revisions
    business_need   text,
    process_owner_member_id bigint REFERENCES members(id) ON DELETE SET NULL,   -- the acceptance authority
    sme_member_id   bigint REFERENCES members(id) ON DELETE SET NULL,
    existing_capability text,                             -- what the base application already does
    proposed_approach   text,
    approach_kind   text CHECK (approach_kind IN ('configuration', 'modification', 'integration', 'none_needed')),
    impact          text,                                 -- data, permissions, controls, other modules
    change_category text CHECK (change_category IN ('routine', 'significant', 'owner_decision')),   -- the approval route (methodology 5.5)
    priority        text CHECK (priority IN ('required_for_launch', 'next', 'later', 'deferred')),  -- BLG-03
    rank            numeric(20,10),                       -- the explicit order, independent of priority; NULL = unordered
    delivery_owner_member_id bigint REFERENCES members(id) ON DELETE SET NULL,     -- the human delivery owner
    technical_reviewer_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    iteration_id    bigint,                               -- the iteration it is selected into (FK in db/013)
    urgent          boolean NOT NULL DEFAULT false,       -- in progress by a recorded urgent-work assignment
    origin_conversation_id bigint,                        -- where it was first discussed (FK in db/015)
    origin          text NOT NULL DEFAULT 'person' CHECK (origin IN ('person', 'agent', 'import', 'split', 'follow_up')),
    current_revision_id bigint,                           -- the versioned content: need, criteria, approach, impact, mappings
    current_candidate_id bigint,                          -- the candidate under test (FK in db/014)
    released_in_release_id bigint,                        -- set when released and verified (FK in db/014)
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (requester_person_id, project_id) REFERENCES project_people (id, project_id),
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (project_id, item_number),
    UNIQUE (id, project_id),
    CHECK (requester_member_id IS NOT NULL OR requester_person_id IS NOT NULL),
    CHECK ((disposition = 'duplicate') = (canonical_item_id IS NOT NULL)),
    CHECK (canonical_item_id IS NULL OR canonical_item_id <> id)
);
ALTER TABLE backlog_items ADD CONSTRAINT backlog_items_canonical_fk FOREIGN KEY (canonical_item_id, project_id) REFERENCES backlog_items (id, project_id);
ALTER TABLE decisions ADD CONSTRAINT decisions_backlog_item_fk FOREIGN KEY (backlog_item_id, project_id) REFERENCES backlog_items (id, project_id);
CREATE INDEX backlog_items_order_idx ON backlog_items (project_id, rank) WHERE disposition IS NULL;
CREATE INDEX backlog_items_status_idx ON backlog_items (project_id, status) WHERE disposition IS NULL;
CREATE INDEX backlog_items_iteration_idx ON backlog_items (iteration_id);
CREATE INDEX backlog_items_title_trgm_idx ON backlog_items USING gin (title gin_trgm_ops);
CREATE TRIGGER backlog_items_touch BEFORE UPDATE ON backlog_items FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE item_modules (
    item_id     bigint NOT NULL,
    module_id   bigint NOT NULL,
    project_id  bigint NOT NULL,
    is_primary  boolean NOT NULL DEFAULT false,
    PRIMARY KEY (item_id, module_id),
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX item_modules_one_primary ON item_modules (item_id) WHERE is_primary;

-- An acceptance criterion keeps its id for the life of the item (VAL-01). Rewording it is a new item
-- revision and makes approvals of the old one stale (APR-04); it is retired, never deleted.
CREATE TABLE acceptance_criteria (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    item_id         bigint NOT NULL,
    criterion_no    integer NOT NULL,
    statement       text NOT NULL,                        -- an observable outcome
    example         text,                                 -- a representative transaction or exception
    retired_at      timestamptz,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    UNIQUE (item_id, criterion_no),
    UNIQUE (id, project_id)
);
CREATE TRIGGER acceptance_criteria_touch BEFORE UPDATE ON acceptance_criteria FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- blocks: from must finish before to can. The trigger below refuses a cycle among `blocks` (BLG-04).
CREATE TABLE item_links (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id    bigint NOT NULL,
    from_item_id  bigint NOT NULL,
    to_item_id    bigint NOT NULL,
    kind          text NOT NULL CHECK (kind IN ('blocks', 'split_from', 'follows', 'relates')),
    planned       boolean NOT NULL DEFAULT false,         -- a blocking dependency that is planned for, not yet resolved (ready's guard)
    created_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (from_item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (to_item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    UNIQUE (from_item_id, to_item_id, kind),
    CHECK (from_item_id <> to_item_id)
);
CREATE INDEX item_links_to_idx ON item_links (to_item_id, kind);

CREATE OR REPLACE FUNCTION item_links_no_cycle() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.kind = 'blocks' AND EXISTS (
        WITH RECURSIVE down(id) AS (
            SELECT NEW.to_item_id
            UNION
            SELECT l.to_item_id FROM item_links l JOIN down d ON l.from_item_id = d.id WHERE l.kind = 'blocks')
        SELECT 1 FROM down WHERE id = NEW.from_item_id) THEN
        RAISE EXCEPTION 'That dependency would make a cycle' USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END$$;
CREATE TRIGGER item_links_no_cycle BEFORE INSERT OR UPDATE ON item_links FOR EACH ROW EXECUTE FUNCTION item_links_no_cycle();

-- Blocked and deferred are flags, never states: each has a reason, a responsible person and a next action.
CREATE TABLE item_flags (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    project_id      bigint NOT NULL,
    item_id         bigint NOT NULL,
    flag            text NOT NULL CHECK (flag IN ('blocked', 'deferred')),
    reason          text NOT NULL,
    responsible_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    next_action     text NOT NULL,
    raised_by       bigint REFERENCES members(id) ON DELETE SET NULL,
    raised_at       timestamptz NOT NULL DEFAULT now(),
    cleared_at      timestamptz,
    cleared_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    cleared_note    text,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX item_flags_live ON item_flags (item_id, flag) WHERE cleared_at IS NULL;
CREATE INDEX item_flags_responsible_idx ON item_flags (responsible_member_id) WHERE cleared_at IS NULL;

-- An estimate has an author, a reviewer, a unit and an uncertainty; story points are optional (BLG-03).
CREATE TABLE item_estimates (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id    bigint NOT NULL,
    item_id       bigint NOT NULL,
    amount        numeric(8,2) NOT NULL CHECK (amount >= 0),
    unit          text NOT NULL CHECK (unit IN ('hours', 'days', 'points')),
    uncertainty   text,
    author_member_id   bigint REFERENCES members(id) ON DELETE SET NULL,
    author_agent_run_id bigint,
    reviewed_by   bigint REFERENCES members(id) ON DELETE SET NULL,
    reviewed_at   timestamptz,
    created_at    timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE
);
CREATE INDEX item_estimates_item_idx ON item_estimates (item_id, created_at DESC);

-- Every transition, with the evidence that allowed it. Status is never set by a generic update (BLG-05).
CREATE TABLE item_status_events (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id    bigint NOT NULL,
    item_id       bigint NOT NULL,
    from_status   text,
    to_status     text NOT NULL,
    reason        text,
    evidence      jsonb NOT NULL DEFAULT '{}'::jsonb,     -- the guard's facts: approval ids, test run ids, iteration, release
    revision_id   bigint,
    by_member_id  bigint REFERENCES members(id) ON DELETE SET NULL,
    occurred_at   timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE
);
CREATE INDEX item_status_events_item_idx ON item_status_events (item_id, occurred_at);

-- The project's Definition of Done. Its checks, as a list, are the content of each revision; a change
-- needs the System Owner's approval (VAL-02).
CREATE TABLE definition_of_done (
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
CREATE TRIGGER definition_of_done_touch BEFORE UPDATE ON definition_of_done FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- One item's standing against one check of the approved Definition of Done, for one candidate.
CREATE TABLE done_checks (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    project_id    bigint NOT NULL,
    item_id       bigint NOT NULL,
    dod_revision_id bigint NOT NULL,
    check_key     text NOT NULL,                          -- the check's key within that revision
    candidate_id  bigint,                                 -- FK in db/014
    outcome       text NOT NULL CHECK (outcome IN ('met', 'not_met', 'not_applicable')),
    note          text,
    na_reason     text,
    checked_by    bigint NOT NULL REFERENCES members(id) ON DELETE RESTRICT,   -- a named human, always
    checked_at    timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (dod_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    CHECK (outcome <> 'not_applicable' OR na_reason IS NOT NULL)
);
CREATE INDEX done_checks_item_idx ON done_checks (item_id, checked_at DESC);

GRANT SELECT, INSERT, UPDATE ON backlog_items, acceptance_criteria, item_flags, item_estimates, definition_of_done TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON item_modules, item_links TO skilliks_rw;
GRANT SELECT, INSERT ON item_status_events, done_checks TO skilliks_rw;

COMMIT;
