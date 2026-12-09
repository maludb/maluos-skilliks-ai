-- 009: discovery. The questionnaire a project started with, answers as revisions, the people and
-- places the answers name, and decisions (DIS-01 to DIS-04).
--
-- provenance: all new. Compared with Spaces' databases and rows (a user-built table) and Help Desk's
-- custom_field_defs (fields on a ticket): neither is a versioned questionnaire with answer history,
-- responders and review. project_people was compared with the CRM's contacts (a relationship the
-- business manages) and the kernel's members (accounts): a person NAMED in discovery may be neither,
-- and becomes a member only when invited.
BEGIN;

-- The seed, as loaded from methodology/ (docs/methodology-format.md). One row per version ever
-- installed; a project keeps the version it started with (NFR-07).
CREATE TABLE methodology_versions (
    version      integer PRIMARY KEY,
    name         text NOT NULL,
    document     jsonb NOT NULL,                          -- the whole validated methodology
    digest       text NOT NULL,
    loaded_at    timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE projects ADD CONSTRAINT projects_methodology_fk FOREIGN KEY (methodology_version) REFERENCES methodology_versions (version);

-- People named in discovery: stakeholders, owners, experts. member_id is set once the person has an
-- account; until then they are a name (and cannot act).
CREATE TABLE project_people (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    name            text NOT NULL,
    job_title       text,
    email           citext,
    side            text NOT NULL DEFAULT 'customer' CHECK (side IN ('customer', 'consultant', 'provider')),
    stake           text CHECK (stake IN ('decides', 'must be consulted', 'must be informed', 'can block')),
    concern         text,
    member_id       bigint REFERENCES members(id) ON DELETE SET NULL,
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (id, project_id)
);
CREATE INDEX project_people_project_idx ON project_people (project_id);
CREATE UNIQUE INDEX project_people_member ON project_people (project_id, member_id) WHERE member_id IS NOT NULL;
CREATE TRIGGER project_people_touch BEFORE UPDATE ON project_people FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TABLE project_departments (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    name            text NOT NULL,
    head_person_id  bigint,
    headcount       integer CHECK (headcount IS NULL OR headcount >= 0),
    in_scope        boolean,
    does            text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (head_person_id, project_id) REFERENCES project_people (id, project_id),
    UNIQUE (project_id, name)
);
CREATE TRIGGER project_departments_touch BEFORE UPDATE ON project_departments FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- An essential business workflow (methodology 5; discovery area "goals").
CREATE TABLE workflows (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    name            text NOT NULL,
    departments     text,
    owner_person_id bigint,
    pain            text,
    essential       boolean NOT NULL DEFAULT true,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (owner_person_id, project_id) REFERENCES project_people (id, project_id),
    UNIQUE (project_id, name)
);
CREATE TRIGGER workflows_touch BEFORE UPDATE ON workflows FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- A project's own copy of each question, so the questionnaire is editable per project without touching
-- the seed (DIS-01). question_key is the seed's id; a question added for one project has origin 'custom'.
CREATE TABLE questions (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    area_key        text NOT NULL,
    section         text NOT NULL,
    question_key    text NOT NULL CHECK (question_key ~ '^[a-z][a-z0-9_]{0,59}$'),
    type            text NOT NULL CHECK (type IN ('text', 'longtext', 'number', 'date', 'boolean', 'choice', 'multi', 'person', 'attachment', 'list')),
    prompt          text NOT NULL,
    required        boolean NOT NULL DEFAULT false,
    options         jsonb,
    unit            text,
    condition       jsonb,                                -- the seed's `when`, shown to the user as a visible rule (DIS-02)
    fields          jsonb,                                -- a list's columns
    role            text,                                 -- a person question: the project role its answer proposes
    record_kind     text,                                 -- a list: the kind of record each row becomes
    origin          text NOT NULL DEFAULT 'seed' CHECK (origin IN ('seed', 'custom', 'agent')),
    sort_order      integer NOT NULL DEFAULT 0,
    assigned_to     bigint REFERENCES members(id) ON DELETE SET NULL,   -- who is asked (My Work)
    retired_at      timestamptz,
    current_answer_revision_id bigint,
    state           text NOT NULL DEFAULT 'unanswered' CHECK (state IN ('unanswered', 'answered', 'not_applicable')),
    lock_version    integer NOT NULL DEFAULT 1,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (project_id, question_key),
    UNIQUE (id, project_id)
);
CREATE INDEX questions_area_idx ON questions (project_id, area_key, sort_order);
CREATE INDEX questions_assigned_idx ON questions (assigned_to) WHERE state = 'unanswered' AND retired_at IS NULL;
CREATE TRIGGER questions_touch BEFORE UPDATE ON questions FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- Every answer ever given. The responder is who SAID it; entered_by is who typed it. They differ when
-- a consultant records what the owner said in a meeting, and that is an answer, never an approval.
CREATE TABLE answer_revisions (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    question_id     bigint NOT NULL,
    revision_no     integer NOT NULL CHECK (revision_no >= 1),
    value           jsonb,                                -- NULL when not applicable
    not_applicable  boolean NOT NULL DEFAULT false,
    na_reason       text,
    responder_person_id bigint,
    source          text NOT NULL DEFAULT 'entered' CHECK (source IN ('entered', 'interview', 'document', 'agent_draft', 'import')),
    source_note     text,                                 -- the meeting, the document
    confidence      text CHECK (confidence IN ('confirmed', 'likely', 'assumed')),
    assumptions     text,
    reviewed_by     bigint REFERENCES members(id) ON DELETE SET NULL,   -- the consultant's review (DIS-01)
    reviewed_at     timestamptz,
    review_note     text,
    conflicts_with  bigint[] NOT NULL DEFAULT '{}',       -- answer revisions this one contradicts; flagged, never resolved by an agent (DIS-04)
    agent_run_id    bigint,
    entered_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (question_id, project_id) REFERENCES questions (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (responder_person_id, project_id) REFERENCES project_people (id, project_id),
    UNIQUE (question_id, revision_no),
    CHECK (not_applicable = (value IS NULL)),
    CHECK (NOT not_applicable OR na_reason IS NOT NULL)
);
ALTER TABLE questions ADD CONSTRAINT questions_current_answer_fk FOREIGN KEY (current_answer_revision_id) REFERENCES answer_revisions (id);

-- A decision: a question, options, a recommendation, an owner, and revisions that are approved or not
-- (DIS-03). The body of each revision (context, options, recommendation, rationale, the option chosen)
-- is a content_revisions row. status is a summary for lists; the approval history is the authority.
CREATE TABLE decisions (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    decision_key    text NOT NULL CHECK (decision_key ~ '^[a-z][a-z0-9_]{0,59}$'),   -- the seed's id, or the project's own
    area_key        text,
    question        text NOT NULL,
    owner_role      text NOT NULL,                        -- the role that decides
    owner_member_id bigint REFERENCES members(id) ON DELETE SET NULL,   -- the person, once known
    record_target   text NOT NULL CHECK (record_target IN ('charter', 'blueprint')),
    status          text NOT NULL DEFAULT 'unanswered'
                    CHECK (status IN ('unanswered', 'proposed', 'awaiting_decision', 'approved', 'rejected', 'superseded')),
    current_revision_id  bigint,
    approved_revision_id bigint,
    superseded_by   bigint REFERENCES decisions(id) ON DELETE SET NULL,
    backlog_item_id bigint,                               -- a design decision linked to the work it came from (FK in db/012)
    origin          text NOT NULL DEFAULT 'seed' CHECK (origin IN ('seed', 'custom', 'agent')),
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (approved_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (project_id, decision_key),
    UNIQUE (id, project_id)
);
CREATE INDEX decisions_status_idx ON decisions (project_id, status);
CREATE INDEX decisions_owner_idx ON decisions (owner_member_id) WHERE status = 'awaiting_decision';
CREATE TRIGGER decisions_touch BEFORE UPDATE ON decisions FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- An answer can inform several decisions (DIS-03).
CREATE TABLE decision_questions (
    decision_id  bigint NOT NULL,
    question_id  bigint NOT NULL,
    project_id   bigint NOT NULL,
    PRIMARY KEY (decision_id, question_id),
    FOREIGN KEY (decision_id, project_id) REFERENCES decisions (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (question_id, project_id) REFERENCES questions (id, project_id) ON DELETE CASCADE
);
CREATE TABLE decision_dependencies (
    decision_id   bigint NOT NULL,
    depends_on_id bigint NOT NULL,
    project_id    bigint NOT NULL,
    PRIMARY KEY (decision_id, depends_on_id),
    FOREIGN KEY (decision_id, project_id) REFERENCES decisions (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (depends_on_id, project_id) REFERENCES decisions (id, project_id) ON DELETE CASCADE,
    CHECK (decision_id <> depends_on_id)
);

GRANT SELECT, INSERT ON methodology_versions, answer_revisions TO skilliks_rw;
GRANT UPDATE (reviewed_by, reviewed_at, review_note, conflicts_with) ON answer_revisions TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE, DELETE ON project_people, project_departments, workflows, questions, decisions,
    decision_questions, decision_dependencies TO skilliks_rw;

COMMIT;
