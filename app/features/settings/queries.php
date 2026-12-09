<?php
declare(strict_types=1);
/**
 * The installation's one settings row, its health, and the caller's own access tokens (slice 0). The settings row is read from the base
 * table behind require_admin(); the tokens table holds only hashes — a raw token exists once, in the mint's answer.
 */
const SETTINGS_MODES = ['consultant', 'customer'];
const TOKEN_SCOPES = ['mcp' => 'mcp', 'api' => 'api'];

/** The one row of app_settings (db/004). */
function find_settings(PDO $pdo): array
{
    return $pdo->query('SELECT * FROM app_settings WHERE id = 1')->fetch();
}

/** True once any customer organization exists: the mode can no longer change (specification 2.1). */
function settings_mode_is_fixed(PDO $pdo): bool
{
    return (bool) $pdo->query('SELECT EXISTS (SELECT 1 FROM customer_organizations)')->fetchColumn();
}

/** $fields: mode, display_name, timezone, iteration_length_days, attachment_max_bytes. Returns the row after. */
function save_settings(PDO $pdo, array $fields, int $actorId): array
{
    $st = $pdo->prepare('UPDATE app_settings SET mode = :mode, display_name = :name, timezone = :tz, iteration_length_days = :len,
                            attachment_max_bytes = :max, updated_by = :by WHERE id = 1');
    $st->execute(['mode' => $fields['mode'], 'name' => $fields['display_name'], 'tz' => $fields['timezone'],
                  'len' => (int) $fields['iteration_length_days'], 'max' => (int) $fields['attachment_max_bytes'], 'by' => $actorId]);
    return find_settings($pdo);
}

/** What /settings/health and /api/v1/health report (NFR-05). No secrets, no customer content. */
function find_health(PDO $pdo): array
{
    $one = static fn (string $sql) => $pdo->query($sql)->fetchColumn();
    $sync = $pdo->query('SELECT last_run_at, last_error, next_cursor FROM directory_sync_state WHERE id = 1')->fetch() ?: [];
    return [
        'methodology_version' => ($v = $one('SELECT max(version) FROM methodology_versions')) === null ? null : (int) $v,
        'instance_uuid' => (string) $one('SELECT instance_uuid FROM instance_identity WHERE id = 1'),
        'instance_has_key' => (bool) $one('SELECT public_key IS NOT NULL FROM instance_identity WHERE id = 1'),
        'tables' => (int) $one("SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE'"),
        'ingest_lag' => (int) $one('SELECT (SELECT COALESCE(max(id), 0) FROM activity_log) - (SELECT last_id FROM activity_ingest_state WHERE id = 1)'),
        'directory' => ['last_run_at' => $sync['last_run_at'] ?? null, 'synced' => ($sync['next_cursor'] ?? null) !== null, 'error' => $sync['last_error'] ?? null],
        'email_queued' => (int) $one("SELECT count(*) FROM notification_outbox WHERE status = 'queued'"),
        'email_failed' => (int) $one("SELECT count(*) FROM notification_outbox WHERE status = 'failed'"),
        'events_queued' => (int) $one("SELECT count(*) FROM outbox_events WHERE status = 'queued'"),
        'events_failed' => (int) $one("SELECT count(*) FROM outbox_events WHERE status = 'failed'"),
        'agent_runs_failed' => (int) $one("SELECT count(*) FROM agent_runs WHERE state = 'failed' AND finished_at > now() - interval '7 days'"),
        'sessions_open' => (int) $one('SELECT count(*) FROM member_sessions WHERE ended_at IS NULL'),
    ];
}

/** The member's tokens, live first, newest first — never a hash. */
function find_my_tokens(PDO $pdo, int $memberId): array
{
    $st = $pdo->prepare('SELECT id, label, scope, created_at, last_used_at, revoked_at, expires_at FROM mcp_access_tokens WHERE member_id = :m ORDER BY revoked_at NULLS FIRST, created_at DESC');
    $st->execute(['m' => $memberId]);
    return $st->fetchAll();
}

/** Mint a token: `mcp_` + 48 hex, stored hashed. Returns ['id', 'raw', 'label', 'scope'] — the raw value's only appearance. */
function mint_token(PDO $pdo, int $memberId, string $label, string $scope): array
{
    $raw = 'mcp_' . bin2hex(random_bytes(24));
    $st = $pdo->prepare('INSERT INTO mcp_access_tokens (member_id, label, token_hash, scope) VALUES (:m, :l, :h, :s) RETURNING id');
    $st->execute(['m' => $memberId, 'l' => $label, 'h' => hash('sha256', $raw), 's' => $scope]);
    return ['id' => (int) $st->fetchColumn(), 'raw' => $raw, 'label' => $label, 'scope' => $scope];
}

/** Revoke one of the member's own live tokens. False when there is none such. */
function revoke_token(PDO $pdo, int $id, int $memberId): bool
{
    $st = $pdo->prepare('UPDATE mcp_access_tokens SET revoked_at = now() WHERE id = :id AND member_id = :m AND revoked_at IS NULL RETURNING id');
    $st->execute(['id' => $id, 'm' => $memberId]);
    return $st->fetchColumn() !== false;
}

/** The label and scope of one of the member's tokens, for the log. */
function find_my_token(PDO $pdo, int $id, int $memberId): ?array
{
    $st = $pdo->prepare('SELECT id, label, scope, revoked_at FROM mcp_access_tokens WHERE id = :id AND member_id = :m');
    $st->execute(['id' => $id, 'm' => $memberId]);
    return $st->fetch() ?: null;
}
