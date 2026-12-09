-- 017: the handoff from the consultant's installation to the customer's (XFR-01 to XFR-06).
--
-- provenance: all new. Nothing in the estate identifies one installation to another
-- (docs/m0-platform-inventory.md, section 10, decision E). Spaces' imports and exports are files a
-- person moves; a transfer moves AUTHORITY, once, between two paired installations.
--
-- The rule the tables serve: a project has one writable copy. projects.authority and
-- projects.authority_generation (db/006) say whether this is it. A package imported here lands as real
-- rows under a project whose authority is 'staged': invisible to work and unwritable until the source
-- has durably committed and this side has verified its receipt.
BEGIN;

-- This installation's identity for transfers. The private key is not in the database: it is a file
-- readable by the application only, and private_key_ref says where (NFR-01).
CREATE TABLE instance_identity (
    id              smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    instance_uuid   uuid NOT NULL DEFAULT gen_random_uuid(),
    name            text NOT NULL DEFAULT '',
    public_key      text,                                 -- ed25519, base64
    private_key_ref text,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);
INSERT INTO instance_identity (id) VALUES (1) ON CONFLICT DO NOTHING;

-- An installation this one has been paired with, by a code shown on one side and typed into the other.
CREATE TABLE instance_peers (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    instance_uuid   uuid NOT NULL UNIQUE,
    name            text NOT NULL,
    base_url        text NOT NULL,
    public_key      text NOT NULL,
    paired_by       bigint REFERENCES members(id) ON DELETE SET NULL,
    paired_at       timestamptz NOT NULL DEFAULT now(),
    revoked_at      timestamptz,
    revoked_by      bigint REFERENCES members(id) ON DELETE SET NULL
);

CREATE TABLE pairing_codes (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code_hash       text NOT NULL UNIQUE,
    created_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    expires_at      timestamptz NOT NULL,
    used_at         timestamptz,
    used_by_instance uuid
);

-- One transfer of one project, as this installation sees it. The same transfer_uuid exists on both
-- sides. state follows the protocol of specification 11 and only moves forward, except abort before
-- the source has committed.
CREATE TABLE transfers (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transfer_uuid   uuid NOT NULL UNIQUE,
    side            text NOT NULL CHECK (side IN ('source', 'target')),
    organization_id bigint REFERENCES customer_organizations(id) ON DELETE SET NULL,
    project_id      bigint REFERENCES projects(id) ON DELETE SET NULL,   -- on the target: the staged project, once imported
    project_uuid    uuid NOT NULL,
    peer_id         bigint NOT NULL REFERENCES instance_peers(id),
    state           text NOT NULL DEFAULT 'preparing'
                    CHECK (state IN ('preparing', 'staged', 'frozen', 'accepted', 'committed', 'activated', 'completed', 'aborted', 'failed')),
    generation      integer NOT NULL,                     -- the authority generation this transfer creates
    package_schema_version integer NOT NULL DEFAULT 1,
    application_version text,
    draft_digest    text,                                 -- the package staged for review
    final_digest    text,                                 -- the package of the frozen snapshot; the receipt binds to it
    snapshot_at     timestamptz,
    entity_counts   jsonb,
    exclusions      jsonb NOT NULL DEFAULT '[]'::jsonb,
    missing_references jsonb NOT NULL DEFAULT '[]'::jsonb,   -- must be empty or resolved before acceptance (XFR-02)
    package_path    text,
    receipt         jsonb,                                -- the signed activation receipt
    acknowledged_at timestamptz,
    last_ok_step    text,
    last_error      text,
    retry_guidance  text,
    started_by      bigint REFERENCES members(id) ON DELETE SET NULL,
    accepted_by     bigint REFERENCES members(id) ON DELETE SET NULL,   -- the target's owner
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX transfers_project_idx ON transfers (project_uuid);
CREATE TRIGGER transfers_touch BEFORE UPDATE ON transfers FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

-- Every step, append-only: the evidence that no moment had two writable copies (AT-18).
CREATE TABLE transfer_events (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transfer_id     bigint NOT NULL REFERENCES transfers(id) ON DELETE CASCADE,
    step            text NOT NULL,
    outcome         text NOT NULL CHECK (outcome IN ('ok', 'failed', 'retried')),
    detail          jsonb NOT NULL DEFAULT '{}'::jsonb,
    by_member_id    bigint REFERENCES members(id) ON DELETE SET NULL,
    occurred_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX transfer_events_transfer_idx ON transfer_events (transfer_id, occurred_at);
CREATE TRIGGER transfer_events_immutable BEFORE UPDATE ON transfer_events FOR EACH ROW EXECUTE FUNCTION skilliks_refuse_change();

-- A person from the source, and who they are here. Unmapped people stay historical names that cannot
-- sign in; a mapping restores attribution, never a privilege (XFR-04).
CREATE TABLE import_mappings (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transfer_id     bigint NOT NULL REFERENCES transfers(id) ON DELETE CASCADE,
    source_actor_ref text NOT NULL,                       -- the source installation's member id
    source_name     text NOT NULL,
    source_email    citext,
    source_kind     text NOT NULL CHECK (source_kind IN ('human', 'agent')),
    target_member_id bigint REFERENCES members(id) ON DELETE SET NULL,
    status          text NOT NULL DEFAULT 'proposed' CHECK (status IN ('proposed', 'confirmed', 'unmapped')),
    confirmed_by    bigint REFERENCES members(id) ON DELETE SET NULL,
    confirmed_at    timestamptz,
    UNIQUE (transfer_id, source_actor_ref)
);

GRANT SELECT, UPDATE ON instance_identity TO skilliks_rw;
GRANT SELECT, INSERT, UPDATE ON instance_peers, pairing_codes, transfers, import_mappings TO skilliks_rw;
GRANT SELECT, INSERT ON transfer_events TO skilliks_rw;

COMMIT;
