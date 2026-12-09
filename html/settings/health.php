<?php
declare(strict_types=1);
/** /settings/health — migrations, queues, failed tasks (screen health; NFR-05). Administrators. */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_once dirname(__DIR__, 2) . '/app/features/settings/queries.php';
require_admin();
$pdo = db();
log_screen_view($pdo, 'health');
render_screen('Health', view('settings/health.php', ['h' => find_health($pdo), 'tz' => member_timezone()]), ['activeNav' => 'health', 'screen' => 'health']);
