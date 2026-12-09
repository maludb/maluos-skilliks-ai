<?php
declare(strict_types=1);
/** GET /api/v1/health — unauthenticated; the kernel's health check and the installer's monitor read it. */
require_once dirname(__DIR__, 3) . '/app/api/bootstrap.php';
api_cors();
api_require_get();
$out = ['ok' => true, 'application' => app_key(), 'version' => '0.1.0', 'database' => 'ok', 'maludb' => 'unconfigured', 'ingest_lag' => null, 'directory' => null,
        'methodology_version' => null, 'migration' => null, 'queues' => null];
try {
    $pdo = db();
    $lag = $pdo->query('SELECT (SELECT COALESCE(max(id), 0) FROM activity_log) - (SELECT last_id FROM activity_ingest_state WHERE id = 1)')->fetchColumn();
    $out['ingest_lag'] = (int) $lag;
    $sync = $pdo->query('SELECT last_run_at, last_error, next_cursor FROM directory_sync_state WHERE id = 1')->fetch();
    $out['methodology_version'] = ($v = $pdo->query('SELECT max(version) FROM methodology_versions')->fetchColumn()) === null ? null : (int) $v;
    $out['migration'] = $pdo->query('SELECT max(filename) FROM schema_migrations')->fetchColumn() ?: null;
    $out['queues'] = ['email' => (int) $pdo->query("SELECT count(*) FROM notification_outbox WHERE status = 'queued'")->fetchColumn(),
                      'events' => (int) $pdo->query("SELECT count(*) FROM outbox_events WHERE status = 'queued'")->fetchColumn()];
    $out['directory'] = ['last_run_at' => json_ts($sync['last_run_at'] ?? null), 'synced' => ($sync['next_cursor'] ?? null) !== null, 'error' => $sync['last_error'] ?? null];
} catch (Throwable $e) {
    error_log('health: ' . $e->getMessage());
    $out['ok'] = false;
    $out['database'] = 'error';
}
if ((string) env('MALUDB_API_URL', '') !== '' && (string) env('MALUDB_API_TOKEN', '') !== '') {
    $out['maludb'] = 'ok';
}
api_json($out, $out['ok'] ? 200 : 503);
