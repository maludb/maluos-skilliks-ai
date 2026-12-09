-- 004: the installation's settings (one row).
--
-- provenance: reuse of the app_settings skeleton (shared-schema.md: Help Desk db/005); the columns
-- are this application's own.
BEGIN;

CREATE TABLE app_settings (
    id                    smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    -- specification 2.1: one codebase and schema, two deployment modes
    mode                  text NOT NULL DEFAULT 'customer' CHECK (mode IN ('consultant', 'customer')),
    display_name          text NOT NULL DEFAULT 'Implementation Manager',   -- 'Skilliks AI' on skilliks.ai
    timezone              text NOT NULL DEFAULT 'UTC',
    iteration_length_days smallint NOT NULL DEFAULT 14 CHECK (iteration_length_days BETWEEN 1 AND 60),  -- ITR-01
    attachment_max_bytes  bigint NOT NULL DEFAULT 26214400 CHECK (attachment_max_bytes > 0),            -- API-04
    updated_by            bigint REFERENCES members(id) ON DELETE SET NULL,
    created_at            timestamptz NOT NULL DEFAULT now(),
    updated_at            timestamptz NOT NULL DEFAULT now()
);
INSERT INTO app_settings (id) VALUES (1) ON CONFLICT DO NOTHING;
CREATE TRIGGER app_settings_touch BEFORE UPDATE ON app_settings FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
GRANT SELECT, UPDATE ON app_settings TO skilliks_rw;

COMMIT;
