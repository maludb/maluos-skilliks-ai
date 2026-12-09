-- 008: attention and files: attachments, notes, the in-app inbox (UX-07), the outbox for email, the
-- durable event outbox (API-05) and idempotency keys (API-02).
--
-- provenance:
--   attachments          reuse: gl/db/009_parties.sql. record_type list is ours. appended: uuid,
--                        organization_id, project_id, visibility.
--   notes                reuse: gl/db/009_parties.sql. appended: organization_id, project_id.
--   notifications        reuse: gl/db/014_recurring_notifications.sql. kind list is ours. appended:
--                        organization_id, project_id, dedupe_key, why, action_url.
--   notification_prefs   reuse: gl/db/014. The kinds defaults are ours.
--   notification_outbox  reuse: gl/db/014 as Spaces has it (no external-party column: every recipient is
--                        a member, the agreed variant in shared-schema.md).
--   outbox_events        new. The estate has an outbox for messages to people, none for events to
--                        consumers; the specification's event payload (API-05) is the shape.
--   idempotency_keys     new. No sibling has one.
BEGIN;

CREATE TABLE attachments (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_type   text NOT NULL CHECK (record_type IN ('answer', 'decision', 'charter', 'blueprint', 'component', 'system', 'workflow',
                                                       'backlog_item', 'test_run', 'release', 'release_attempt', 'knowledge_entry',
                                                       'conversation_message', 'observation', 'installation_check', 'transfer')),
    record_id     bigint NOT NULL,
    filename      text NOT NULL,
    mime_type     text NOT NULL,
    byte_size     bigint NOT NULL CHECK (byte_size >= 0),
    sha256        text NOT NULL,
    storage_path  text NOT NULL,
    uploaded_by   bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI)
    uuid            uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    visibility      text NOT NULL DEFAULT 'project' CHECK (visibility IN ('project', 'consultant_private')),   -- XFR-01: private records are not exported
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE
);
CREATE INDEX attachments_record_idx ON attachments (record_type, record_id);
CREATE INDEX attachments_uploaded_by_idx ON attachments (uploaded_by);
CREATE INDEX attachments_project_idx ON attachments (project_id);

CREATE TABLE notes (
    id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    record_type   text NOT NULL,
    record_id     bigint NOT NULL,
    member_id     bigint REFERENCES members(id) ON DELETE SET NULL,
    body          text NOT NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI)
    organization_id bigint NOT NULL,
    project_id      bigint NOT NULL,
    FOREIGN KEY (project_id, organization_id) REFERENCES projects (id, organization_id) ON DELETE CASCADE
);
CREATE INDEX notes_record_idx ON notes (record_type, record_id, created_at DESC);
CREATE INDEX notes_member_idx ON notes (member_id);

CREATE TABLE notifications (
    id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    member_id    bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    kind         text NOT NULL CHECK (kind IN ('question_assigned', 'decision_awaiting', 'review_requested', 'test_assigned',
                                               'approval_stale', 'item_blocked', 'item_returned', 'iteration_starting', 'iteration_closing',
                                               'release_awaiting', 'release_outcome', 'verification_needed', 'agent_proposal',
                                               'membership_changed', 'delegation_received', 'transfer_step', 'mentioned')),
    record_type  text,
    record_id    bigint,
    title        text NOT NULL,
    body         text,
    read_at      timestamptz,
    created_at   timestamptz NOT NULL DEFAULT now(),
    -- appended (Skilliks AI)
    organization_id bigint,
    project_id      bigint,
    dedupe_key      text,                                 -- one notice per cause (UX-07)
    why             text,                                 -- why it matters (UX-01)
    action_url      text
);
CREATE INDEX notifications_member_idx ON notifications (member_id, created_at DESC) WHERE read_at IS NULL;
CREATE INDEX notifications_record_idx ON notifications (record_type, record_id);
CREATE UNIQUE INDEX notifications_dedupe ON notifications (member_id, dedupe_key) WHERE dedupe_key IS NOT NULL;

CREATE TABLE notification_prefs (
    member_id      bigint PRIMARY KEY REFERENCES members(id) ON DELETE CASCADE,
    email_enabled  boolean NOT NULL DEFAULT true,
    text_enabled   boolean NOT NULL DEFAULT false,
    kinds          text[] NOT NULL DEFAULT '{decision_awaiting,review_requested,test_assigned,release_awaiting,verification_needed,approval_stale}',
    text_kinds     text[] NOT NULL DEFAULT '{}',
    updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE notification_outbox (
    id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    channel        text NOT NULL CHECK (channel IN ('email', 'text')),
    member_id      bigint NOT NULL REFERENCES members(id) ON DELETE CASCADE,
    to_email       citext,                                                 -- the member's address at send time
    kind           text NOT NULL,
    record_type    text,
    record_id      bigint,
    dedupe_key     text,
    subject        text,
    body           text NOT NULL,
    body_html      text,
    status         text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'skipped', 'failed')),
    attempts       integer NOT NULL DEFAULT 0,
    detail         text,
    provider_ref   text,                                                   -- MaluMail's message id
    send_after     timestamptz NOT NULL DEFAULT now(),
    sent_at        timestamptz,
    created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX notification_outbox_dedupe ON notification_outbox (dedupe_key) WHERE dedupe_key IS NOT NULL;
CREATE INDEX notification_outbox_queue_idx ON notification_outbox (status, send_after) WHERE status = 'queued';
CREATE INDEX notification_outbox_member_idx ON notification_outbox (member_id, created_at DESC);
CREATE INDEX notification_outbox_record_idx ON notification_outbox (record_type, record_id);

-- Durable events, written in the same transaction as the change they report (NFR-02), delivered at
-- least once; a consumer deduplicates by event_id (API-05). No secrets and no unrestricted customer
-- content in the payload.
CREATE TABLE outbox_events (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id        uuid NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    event_type      text NOT NULL,                        -- entity.verb, as the activity log has it
    schema_version  integer NOT NULL DEFAULT 1,
    organization_id bigint,
    project_id      bigint,
    subject_type    text,
    subject_id      bigint,
    subject_revision bigint,
    actor_id        bigint,
    occurred_at     timestamptz NOT NULL DEFAULT now(),
    correlation_id  text,
    payload         jsonb NOT NULL DEFAULT '{}'::jsonb,
    status          text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'delivered', 'failed')),
    attempts        integer NOT NULL DEFAULT 0,
    next_attempt_at timestamptz NOT NULL DEFAULT now(),
    last_error      text,
    delivered_at    timestamptz
);
CREATE INDEX outbox_events_queue_idx ON outbox_events (next_attempt_at) WHERE status = 'queued';
CREATE INDEX outbox_events_project_idx ON outbox_events (project_id, occurred_at DESC);

-- A retried mutation returns the first result; the same key with a different body is a conflict (API-02).
CREATE TABLE idempotency_keys (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    idempotency_key text NOT NULL,
    organization_id bigint,
    actor_ref       text NOT NULL,                        -- member id, agent run or service token
    action          text NOT NULL,
    body_digest     text NOT NULL,
    result_status   integer,
    result          jsonb,
    created_at      timestamptz NOT NULL DEFAULT now(),
    expires_at      timestamptz NOT NULL DEFAULT now() + interval '7 days',
    UNIQUE (idempotency_key, actor_ref, action)
);
CREATE INDEX idempotency_keys_expires_idx ON idempotency_keys (expires_at);

GRANT SELECT, INSERT, UPDATE, DELETE ON attachments, notes, notifications, notification_prefs, notification_outbox,
    outbox_events, idempotency_keys TO skilliks_rw;

COMMIT;
