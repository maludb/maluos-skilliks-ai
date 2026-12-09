<?php
declare(strict_types=1);
/** /settings/ — the installation's one settings row (screen settings). Administrators. */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_once dirname(__DIR__, 2) . '/app/features/settings/queries.php';
require_once dirname(__DIR__, 2) . '/app/features/settings/present.php';
require_admin();
$pdo = db();
$s = find_settings($pdo);
log_screen_view($pdo, 'settings');
if (wants_json()) {
    respond_screen(['settings' => present_settings($s)]);
}
render_screen('Settings', view('settings/page.php', ['s' => $s, 'errors' => [], 'modeFixed' => settings_mode_is_fixed($pdo)]), ['activeNav' => 'settings', 'screen' => 'settings', 'entity' => 'app_settings', 'recordId' => '1']);
