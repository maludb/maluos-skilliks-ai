-- 015: module knowledge (KNO-01, KNO-02), conversations (UX-04) and document exports (DOC-01).
--
-- provenance:
--   knowledge_entries      new. Compared with Help Desk's articles (a published help article) and
--                          Spaces' pages (free-form): a guide section here is bound to a module, has
--                          separate draft and approved revisions with two kinds of approver, and names
--                          the application version it was verified against.
--   conversations, conversation_messages   new. `messages` is already two shapes in the estate (a
--                          ticket's correspondence, a channel message); this is a third concept (the
--                          discussion a record came from, with an integrity digest), so it takes its
--                          own name, as shared-schema.md requires.
--   document_exports       new. Compared with Spaces' exports (a file a person asked for): an export
--                          here is a snapshot that records the revisions it was rendered from.
BEGIN;

-- One section of a module's Knowledge and Operations Guide (methodology 8, template F).
CREATE TABLE knowledge_entries (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    module_id       bigint NOT NULL,
    section         text NOT NULL CHECK (section IN ('purpose', 'workflow', 'business_rule', 'configuration', 'integration',
                                                     'user_guidance', 'operations', 'escalation', 'decision_history')),
    title           text NOT NULL,
    content_kind    text NOT NULL CHECK (content_kind IN ('business', 'technical')),   -- who approves it (KNO-02)
    current_revision_id  bigint,                          -- the draft; agents must say when they use it
    approved_revision_id bigint,                          -- what approved retrieval returns
    verified_version text,                                -- the application version the approved text was checked against
    stale           boolean NOT NULL DEFAULT false,       -- flagged by an agent or a release; a person clears it
    stale_reason    text,
    sort_order      integer NOT NULL DEFAULT 0,
    retired_at      timestamptz,
    lock_version    integer NOT NULL DEFAULT 1,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    FOREIGN KEY (module_id, project_id) REFERENCES project_modules (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (current_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    FOREIGN KEY (approved_revision_id, project_id) REFERENCES content_revisions (id, project_id),
    UNIQUE (id, project_id)
);
CREATE INDEX knowledge_entries_module_idx ON knowledge_entries (module_id, section, sort_order);
CREATE TRIGGER knowledge_entries_touch BEFORE UPDATE ON knowledge_entries FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- The knowledge change an item brought, so the guide moves with the work (KNO-02).
CREATE TABLE knowledge_item_links (
    entry_id    bigint NOT NULL,
    item_id     bigint NOT NULL,
    project_id  bigint NOT NULL,
    revision_id bigint,
    PRIMARY KEY (entry_id, item_id),
    FOREIGN KEY (entry_id, project_id) REFERENCES knowledge_entries (id, project_id) ON DELETE CASCADE,
    FOREIGN KEY (item_id, project_id) REFERENCES backlog_items (id, project_id) ON DELETE CASCADE
);

-- The discussion a record came from. Chat is context, never the authoritative record (UX-04).
CREATE TABLE conversations (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    subject_type    text,                                 -- the record it is about, when there is one
    subject_id      bigint,
    title           text,
    kind            text NOT NULL DEFAULT 'discussion' CHECK (kind IN ('discussion', 'interview', 'agent_session')),
    visibility      text NOT NULL DEFAULT 'project' CHECK (visibility IN ('project', 'consultant_private')),
    started_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE,
    UNIQUE (id, project_id)
);
CREATE INDEX conversations_subject_idx ON conversations (subject_type, subject_id);
CREATE TRIGGER conversations_touch BEFORE UPDATE ON conversations FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
ALTER TABLE backlog_items ADD CONSTRAINT backlog_items_conversation_fk FOREIGN KEY (origin_conversation_id, project_id) REFERENCES conversations (id, project_id);

CREATE TABLE conversation_messages (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    project_id      bigint NOT NULL,
    conversation_id bigint NOT NULL,
    actor_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    actor_name      text NOT NULL,                        -- as displayed then; survives a handoff
    actor_kind      text NOT NULL CHECK (actor_kind IN ('human', 'agent', 'system')),
    agent_run_id    bigint,
    body            text NOT NULL,
    digest          text NOT NULL CHECK (digest ~ '^[0-9a-f]{64}$'),   -- sha256 of the body
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (conversation_id, project_id) REFERENCES conversations (id, project_id) ON DELETE CASCADE
);
CREATE INDEX conversation_messages_conversation_idx ON conversation_messages (conversation_id, created_at);
CREATE TRIGGER conversation_messages_immutable BEFORE UPDATE ON conversation_messages FOR EACH ROW EXECUTE FUNCTION skilliks_refuse_change();

-- A rendered snapshot of one of the six records (DOC-01): never a second source of truth.
CREATE TABLE document_exports (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    document_kind   text NOT NULL CHECK (document_kind IN ('charter', 'blueprint', 'backlog_item', 'iteration', 'release', 'module_guide')),
    subject_id      bigint NOT NULL,
    template_version integer NOT NULL,
    revisions       jsonb NOT NULL,                       -- the record ids and revisions it was rendered from
    format          text NOT NULL DEFAULT 'markdown' CHECK (format IN ('markdown')),
    storage_path    text NOT NULL,
    sha256          text NOT NULL,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at      timestamptz NOT NULL DEFAULT now(),
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE
);
CREATE INDEX document_exports_subject_idx ON document_exports (document_kind, subject_id, created_at DESC);

GRANT SELECT, INSERT, UPDATE ON knowledge_entries, conversations TO skilliks_rw;
GRANT SELECT, INSERT, DELETE ON knowledge_item_links TO skilliks_rw;
GRANT SELECT, INSERT ON conversation_messages, document_exports TO skilliks_rw;

COMMIT;
