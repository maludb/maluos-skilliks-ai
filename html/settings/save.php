<?php
declare(strict_types=1);
/** Action `settings_save` (log `settings.save`, before/after). Administrators, a person. The UI posts the attachment limit in MB; the manifest in bytes. */
require_once dirname(__DIR__, 2) . '/app/bootstrap.php';
require_once dirname(__DIR__, 2) . '/app/features/settings/queries.php';
require_once dirname(__DIR__, 2) . '/app/features/settings/present.php';
require_post();
verify_csrf();
require_admin();
require_human_actor('settings.save');
$pdo = db();
$before = find_settings($pdo);
$f = [];
$f['mode'] = request_string('mode', (string) $before['mode']);
$f['display_name'] = trim(request_string('display_name', (string) $before['display_name']));
$f['timezone'] = request_string('timezone', (string) $before['timezone']);
$f['iteration_length_days'] = request_integer('iteration_length_days') ?? (int) $before['iteration_length_days'];
$mb = request_string('attachment_max_mb');
$f['attachment_max_bytes'] = $mb !== '' ? (int) round((float) $mb * 1048576) : (request_integer('attachment_max_bytes') ?? (int) $before['attachment_max_bytes']);
$errors = [];
if (!in_array($f['mode'], SETTINGS_MODES, true)) { $errors[] = 'The mode is consultant or customer.'; }
if ($f['mode'] !== $before['mode'] && settings_mode_is_fixed($pdo)) { $errors[] = 'The mode cannot change once an organization exists.'; }
if ($f['display_name'] === '' || mb_strlen($f['display_name']) > 60) { $errors[] = 'The name is 1 to 60 characters.'; }
if (!in_array($f['timezone'], timezone_identifiers_list(), true)) { $errors[] = 'That is not a time zone.'; }
if ($f['iteration_length_days'] < 1 || $f['iteration_length_days'] > 60) { $errors[] = 'An iteration is 1 to 60 days.'; }
if ($f['attachment_max_bytes'] < 1) { $errors[] = 'The attachment limit is above zero.'; }
if ($errors !== []) {
    emit_action_status(false, ['errors' => $errors]);
    if (wants_json()) { respond_invalid($errors); }
    http_response_code(422);
    header('HX-Retarget: #page-content');
    header('HX-Reswap: innerHTML');
    echo view('settings/page.php', ['s' => $f + $before, 'errors' => $errors, 'modeFixed' => settings_mode_is_fixed($pdo)]);
    exit;
}
$after = save_settings($pdo, $f, (int) current_member_id());
$b = []; $a = [];
foreach (['mode', 'display_name', 'timezone', 'iteration_length_days', 'attachment_max_bytes'] as $k) { if ($before[$k] != $after[$k]) { $b[$k] = $before[$k]; $a[$k] = $after[$k]; } }
log_activity($pdo, 'settings.save', 'app_settings', 1, ['before' => $b, 'after' => $a]);
emit_action_status(true, ['did' => $a === [] ? 'The settings are unchanged' : 'Saved the settings (' . implode(', ', array_keys($a)) . ')', 'record_id' => 1, 'refresh' => 'settingsChanged']);
saved_go('/settings/', 'settingsChanged');
